import mmap
import re
import struct
import sys
from pathlib import Path

from elftools.elf.elffile import ELFFile


def require(condition, message):
    if not condition:
        raise SystemExit("firefox-runtime-patch: " + message)


def literal(data):
    return '"' + "".join(rf"\x{byte:02x}" for byte in data) + '"'


path = Path(sys.argv[1])
with path.open("rb") as stream:
    image = mmap.mmap(stream.fileno(), 0, access=mmap.ACCESS_READ)
    elf = ELFFile(stream)
    require(
        elf["e_machine"] == "EM_X86_64" and elf.elfclass == 64 and elf.little_endian,
        "expected x86-64 ELF",
    )
    note = elf.get_section_by_name(".note.gnu.build-id")
    text = elf.get_section_by_name(".text")
    ro = elf.get_section_by_name(".rodata")
    sym = elf.get_section_by_name(".symtab")
    require(
        all((note, text, ro, sym)), "missing build ID, text, rodata or local symbols"
    )
    names = elf.get_section(sym["sh_link"]).data()
    symbols = sym.data()
    build_id = note.data()

# Only read names for these functions. Firefox's local symbol table also
# includes less stable C++ signatures, especially for WorkerPrivate.
functions = {
    "platform": b"_ZN7mozilla3dom9Navigator11GetPlatformE",
    "worker": b"_ZN7mozilla3dom13WorkerPrivate11ConstructorE",
    "assign": b"_ZN12nsTSubstringIDsE11AssignASCIIEPKcm\0",
    "latency": b"_ZN7mozilla3dom12AudioContext13OutputLatencyEv\0",
    "text": b"_ZN21nsPlainTextSerializer4InitE",
    "output": b"_ZN21nsPlainTextSerializer13OutputManagerC2E",
    "blob": b"_ZN7mozilla3dom7BlobSet16AppendUTF8StringE",
    "multipart": b"_ZN7mozilla3dom17MultipartBlobImpl14InitializeBlobE",
    "utf8": b"_ZN12nsTSubstringIcE6AssignEPKcmRKSt9nothrow_t\0",
    "replace": b"_ZN12nsTSubstringIcE16ReplaceSubstringEPKcS2_RKSt9nothrow_t\0",
    "compression": b"_ZN7mozilla3dom11compression31ZLibCompressionStreamAlgorithms4InitE",
}
found = {}
prefixes = tuple(functions.values())
for name, info, _, _, addr, size in struct.iter_unpack("<IBBHQQ", symbols):
    if info & 15 != 2 or not names.startswith(prefixes, name):
        continue
    key = next(k for k, prefix in functions.items() if names.startswith(prefix, name))
    require(key not in found, f"ambiguous symbol: {key}")
    off = addr - text["sh_addr"]
    require(
        0 <= off and size and off + size <= text["sh_size"], f"invalid symbol: {key}"
    )
    pos = text["sh_offset"] + off
    found[key] = addr, image[pos : pos + size]
missing = functions.keys() - found.keys() - {"blob", "output"}
require(not missing, f"missing symbols: {missing}")


def constant(address, data):
    offset = address - ro["sh_addr"]
    start = ro["sh_offset"] + offset
    return (
        0 <= offset <= ro["sh_size"] - len(data)
        and image[start : start + len(data)] == data
    )


def emit(key, addr, original, replacement, helper=None):
    require(len(original) == len(replacement), "patch size mismatch")
    immediate = replacement.index(b"\x48\xb8" + bytes(8)) + 2 if helper else 0
    print(f"{key}: {addr:#x}", file=sys.stderr)
    print(
        f"  {{{addr:#x}, {len(original)}, {literal(original)}, {literal(replacement)}, "
        f"{immediate}, (uintptr_t){helper or 0}}},"
    )


print(f'#define WRAPPED "{path}"')
print(f'#define STOCK "{path.resolve(strict=True)}"')
print(f'#define NOTE_OFFSET {note["sh_addr"]:#x}')
print(f"#define NOTE {literal(build_id)}")
print("static const struct site sites[] = {")
# AssignASCII reads the specified length, so no shared strings need editing.
win = image.find(b"Win32k Lockdown", ro["sh_offset"], ro["sh_offset"] + ro["sh_size"])
require(win >= 0, "missing Win32 literal")
win += ro["sh_addr"] - ro["sh_offset"]
for key in ("platform", "worker"):
    addr, code = found[key]
    # lea rsi, [rip+disp32]; mov edx, 12; [mov rdi, rbx]; call AssignASCII
    matches = []
    for m in re.finditer(
        rb"\x48\x8d\x35(.{4})\xba\x0c\0\0\0(?:\x48\x89\xdf)?\xe8(.{4})", code, re.S
    ):
        pc = addr + m.start()
        source = pc + 7 + int.from_bytes(m[1], "little", signed=True)
        callee = addr + m.end() + int.from_bytes(m[2], "little", signed=True)
        if constant(source, b"Linux x86_64\0") and callee == found["assign"][0]:
            matches.append((pc, m[0][:12]))
    require(
        len(matches) == 1,
        f"{key}: expected one Linux platform assignment, got {len(matches)}",
    )
    pc, original = matches[0]
    emit(
        key,
        pc,
        original,
        b"\x48\x8d\x35" + struct.pack("<i", win - (pc + 7)) + b"\xba\x05\0\0\0",
    )

# Keep the shutdown branch and both observed epilogues. The common 17-byte
# block tests the privacy flag and loads Linux's 25 ms fallback into xmm0.
addr, code = found["latency"]
m = re.match(
    rb"\x0f\x57\xc0\x80\xbf.{4}\x00(?:(?P<esr>\x74\x03\x31\xc0\xc3)|\x75\x11)"
    rb"(?P<block>\x80\xbf.{4}\x00\x74(?(esr)\x0a|\x0b)\xf2\x0f\x10\x05(?P<disp>.{4}))"
    rb"(?(esr)\xeb\xea|\x31\xc0\xc3)",
    code,
    re.S,
)
require(m, "unknown AudioContext::OutputLatency layout")
source = addr + m.end("block") + int.from_bytes(m["disp"], "little", signed=True)
require(constant(source, struct.pack("<d", 0.025)), "unexpected Linux latency constant")
# movabs rax, bits(0.04); movq xmm0, rax; xor eax, eax. ESR has no 0.04 in rodata.
emit(
    "latency",
    addr + m.start("block"),
    m["block"],
    b"\x48\xb8" + struct.pack("<d", 0.04) + b"\x66\x48\x0f\x6e\xc0\x31\xc0",
)

# DetermineLineBreak merges the default case with explicit LF on Linux.
# Test the parity of the two line-break flags: neither or both means CRLF,
# exactly one keeps Gecko's explicit CR or LF branch. ECX contains ~flags.
addr, code = found.get("output", found["text"])
pattern = rb"\xf7\xc1\x00\x06\x00\x00(?:\x75\x0e|\x0f\x84....)"
branches = list(re.finditer(pattern, code, re.S))
require(
    len(branches) == 1 and b"\x89\xf1\xf7\xd1" in code[: branches[0].start()],
    "unknown plain-text serializer flags",
)
m = branches[0]
short = m[0][6] == 0x75
crlf = m.end() if short else m.end() + struct.unpack("<i", m[0][-4:])[0]
require(
    code[crlf : crlf + 3] == b"\x48\x8d\x35"
    and code[crlf + 7 : crlf + 12] == b"\xba\x02\0\0\0"
    and constant(
        addr + crlf + 7 + struct.unpack_from("<i", code, crlf + 3)[0], b"\r\0\n\0\0\0"
    ),
    "unexpected serializer CRLF branch",
)
emit(
    "selection",
    addr + m.start(),
    m[0],
    b"\xf6\xc5\x06\x90\x90\x90" + (b"\x7b\x0e" if short else b"\x0f\x8a" + m[0][-4:]),
)

# AppendUTF8String is inlined in InitializeBlob on newer builds. Its Linux
# fast path skips conversion for LF-only strings. Replace the whole native
# block up to the final test of the fallible string operation, retaining the
# existing error path. Validate both calls and the stack slot before use.
addr, code = found.get("blob", found["multipart"])
pattern = (
    rb"\x8b\x54\x24(.)\x48\x85\xd2\x0f\x84....\x4c\x8b[\x64\x7c]\x24(.)"
    rb"\x4c\x89[\xe7\xff]\xbe\x0d\0\0\0\xe8....\x48\x85\xc0\x0f\x84...."
    rb"\x44\x29[\xe0\xf8]\x83\xf8\xff\x0f\x84...."
    rb"\x48\x8d\x35(....)\x48\x8d\x7c\x24\2\xe8(....)\x84\xc0"
    rb"(?:\x74.|\x0f\x84....|\x75\x0a\xb8\x0e\0\x07\x80\xe9....)"
    rb"\x48\x8d\x35(....)\x48\x8d\x7c\x24\2\xe8(....)(?=\x84\xc0)"
)
blocks = list(re.finditer(pattern, code, re.S))
require(len(blocks) == 1, "unknown Blob native conversion")
m = blocks[0]
require(m[1][0] == m[2][0] + 8 and m[1][0] < 128, "unexpected Blob string layout")
for group, data in ((3, b"\r\n\0"), (5, b"\r\0")):
    literal_addr = addr + m.end(group) + struct.unpack("<i", m[group])[0]
    target = addr + m.end(group + 1) + struct.unpack("<i", m[group + 1])[0]
    require(
        constant(literal_addr, data) and target == found["replace"][0],
        "unexpected Blob replacement call",
    )
# Pass the nsCString and Gecko's fallible Assign(const char*, size_t).
pc = addr + m.start()
call = (
    b"\x48\x8d\x7c\x24"
    + m[2]
    + b"\x48\x8d\x35"
    + struct.pack("<i", found["utf8"][0] - (pc + 12))
)
call += b"\x48\xb8" + bytes(8) + b"\xff\xd0"
emit("blob", pc, m[0], call.ljust(len(m[0]), b"\x90"), "native_endings")

# Only CompressionStream's zlib initializer, not HTTP or file compression.
# Keep the original format lookup, stream address and error handling.
addr, code = found["compression"]
m = re.match(
    rb"\x53\x31\xdb\xb9\0\0\0\0\x40\x80\xfe\x02\x77\x0e\x40\x0f\xb6\xc6"
    rb"\x48\x8d\x0d(....)\x8b\x0c\x81\x48\x83\xc7\x10"
    rb"(\x48\x8d\x05....\xbe\xff\xff\xff\xff\xba\x08\0\0\0\x41\xb8\x08\0\0\0"
    rb"\x45\x31\xc9\x6a\x70\x50\xe8....\x48\x83\xc4\x10)\x3c\xfc",
    code,
    re.S,
)
require(
    m
    and constant(
        addr + m.end(1) + struct.unpack("<i", m[1])[0], struct.pack("<iii", 15, -15, 31)
    ),
    "unexpected CompressionStream window bits or zlib ABI",
)
call = b"\x89\xce\x48\xb8" + bytes(8) + b"\xff\xd0"
emit(
    "gzip", addr + m.start(2), m[2], call.ljust(len(m[2]), b"\x90"), "init_compression"
)
print("};")
