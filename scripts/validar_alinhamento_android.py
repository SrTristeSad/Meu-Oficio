#!/usr/bin/env python3
"""Verifica o alinhamento nativo de 16 KiB de um APK e/ou AAB, sem dependências.

Uso: python scripts/validar_alinhamento_android.py app-debug.apk app-release.aab
Não substitui bundletool validate, zipalign ou teste em dispositivo de 16 KiB.
"""
import argparse
import struct
import sys
import zipfile
from pathlib import Path

PAGE = 16 * 1024


def require(condition, message):
    if not condition:
        raise ValueError(message)


def elf_alignments(data):
    """Retorna os alinhamentos dos segmentos PT_LOAD (ELF32/ELF64)."""
    require(len(data) >= 16 and data[:4] == b'\x7fELF', 'cabeçalho ELF inválido')
    require(data[4] in (1, 2) and data[5] in (1, 2), 'classe/ordem ELF inválida')
    endian = '<' if data[5] == 1 else '>'
    is_64 = data[4] == 2
    header = endian + ('HHIQQQIHHHHHH' if is_64 else 'HHIIIIIHHHHHH')
    program = endian + ('IIQQQQQQ' if is_64 else 'IIIIIIII')
    fields = struct.unpack_from(header, data, 16)
    start, entry_size, count = fields[4], fields[8], fields[9]
    require(count > 0 and entry_size >= struct.calcsize(program)
            and start + entry_size * count <= len(data), 'tabela ELF inválida')
    result = []
    for i in range(count):
        ph = struct.unpack_from(program, data, start + i * entry_size)
        if ph[0] != 1:  # PT_LOAD
            continue
        offset, vaddr = (ph[2], ph[3]) if is_64 else (ph[1], ph[2])
        alignment = ph[-1]
        require(alignment >= PAGE and alignment % PAGE == 0,
                f'PT_LOAD com alinhamento {alignment}, mínimo {PAGE}')
        require((vaddr - offset) % PAGE == 0, 'PT_LOAD com offset incongruente')
        result.append(alignment)
    require(result, 'biblioteca sem PT_LOAD')
    return result


def read_varint(data, pos):
    value = 0
    for shift in range(0, 70, 7):
        require(pos < len(data), 'protobuf truncado')
        byte = data[pos]
        pos += 1
        value |= (byte & 127) << shift
        if byte < 128:
            return value, pos
    raise ValueError('varint protobuf inválido')


def protobuf_fields(data):
    """Decodifica apenas os tipos wire necessários; não depende de protoc."""
    pos = 0
    fields = {}
    while pos < len(data):
        tag, pos = read_varint(data, pos)
        number, wire = tag >> 3, tag & 7
        require(number > 0, 'campo protobuf inválido')
        if wire == 0:
            value, pos = read_varint(data, pos)
        elif wire == 2:
            size, pos = read_varint(data, pos)
            require(pos + size <= len(data), 'protobuf truncado')
            value = data[pos:pos + size]
            pos += size
        elif wire in (1, 5):
            size = 8 if wire == 1 else 4
            require(pos + size <= len(data), 'protobuf truncado')
            value = data[pos:pos + size]
            pos += size
        else:
            raise ValueError(f'tipo protobuf não suportado: {wire}')
        fields[number] = value
    return fields


def bundle_alignment(config):
    # Esquema oficial do bundletool 1.18.3: BundleConfig.optimizations (2)
    # -> uncompress_native_libraries (2) -> enabled (1) e alignment (2).
    opt = protobuf_fields(protobuf_fields(config).get(2, b''))
    native = protobuf_fields(opt.get(2, b''))
    require(native.get(1) == 1, 'AAB não declara bibliotecas nativas descomprimidas')
    alignment = native.get(2, 0)
    require(alignment in (2, 3), 'AAB não declara PAGE_ALIGNMENT_16K/64K')
    return 16 if alignment == 2 else 64


def zip_data_offset(stream, entry):
    stream.seek(entry.header_offset)
    hdr = stream.read(30)
    require(len(hdr) == 30 and hdr[:4] == b'PK\x03\x04', 'cabeçalho ZIP inválido')
    name_len, extra_len = struct.unpack_from('<HH', hdr, 26)
    return entry.header_offset + 30 + name_len + extra_len


def verify(path):
    aab = path.suffix.lower() == '.aab'
    require(aab or path.suffix.lower() == '.apk', 'esperado APK ou AAB')
    count = 0
    flutter_abis = set()
    with path.open('rb') as raw, zipfile.ZipFile(raw) as archive:
        require(archive.testzip() is None, 'ZIP corrompido')
        if aab:
            print(f'{path.name}: PAGE_ALIGNMENT_{bundle_alignment(archive.read("BundleConfig.pb"))}K')
        for entry in archive.infolist():
            if not entry.filename.endswith('.so'):
                continue
            try:
                alignments = elf_alignments(archive.read(entry))
                if not aab and entry.compress_type == zipfile.ZIP_STORED:
                    require(zip_data_offset(raw, entry) % PAGE == 0,
                            'biblioteca descomprimida não alinhada no APK')
            except (ValueError, struct.error) as exc:
                raise ValueError(f'{entry.filename}: {exc}') from exc
            if entry.filename.endswith('/libflutter.so'):
                flutter_abis.add(entry.filename.split('/')[-2])
            count += 1
            print(f'OK {entry.filename}: ELF mínimo {min(alignments)} bytes')
        require({'arm64-v8a', 'armeabi-v7a', 'x86_64'}.issubset(flutter_abis),
                'ABIs Flutter esperadas ausentes')
    print(f'{path.name}: {count} bibliotecas verificadas.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('packages', nargs='+', type=Path)
    args = parser.parse_args()
    try:
        for path in args.packages:
            verify(path)
    except (OSError, ValueError, KeyError, TypeError, struct.error, zipfile.BadZipFile) as exc:
        print(f'FALHA: {exc}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
