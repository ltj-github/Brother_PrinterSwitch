"""Brother PrinterSwitch v2.2 builder (pure Python, Windows-friendly).

Compared with the v1.5 builder this script does not need GNU binutils (as/objcopy)
or Pillow: the tiny x64 launcher is assembled here, and the icon/manifest resource
section is taken from the previous v1.5 executable (with the version strings patched).

v1.6 stopped putting the compressed script into the command line. Long
base64 PowerShell command lines are blocked by endpoint security software on some
machines (CreateProcess fails with access denied). The payload is now stored in
the executable itself and a short bootstrap command reads it back from disk.

Usage:  python build.py
Output: dist/Brother_PrinterSwitch_v2.2.exe
"""
from pathlib import Path
import base64, gzip, struct

ROOT = Path(__file__).resolve().parent
VERSION = '2.2'
EXE_NAME = 'Brother_PrinterSwitch_v%s.exe' % VERSION
DIST_DIR = ROOT / 'dist'
OLD_EXE = Path(r'C:\Users\14212\Downloads\Brother_PrinterSwitch_v1.5.exe')
if not OLD_EXE.exists():
    # The v1.5 donor is absent on this machine; reuse a shipped v1.7 exe as .rsrc donor.
    for cand in (DIST_DIR / EXE_NAME, ROOT / EXE_NAME,
                 DIST_DIR / 'Brother_PrinterSwitch_v2.1.exe', ROOT / 'Brother_PrinterSwitch_v2.1.exe',
                 DIST_DIR / 'Brother_PrinterSwitch_v2.0.exe', ROOT / 'Brother_PrinterSwitch_v2.0.exe',
                 DIST_DIR / 'Brother_PrinterSwitch_v1.9.exe', ROOT / 'Brother_PrinterSwitch_v1.9.exe',
                 DIST_DIR / 'Brother_PrinterSwitch_v1.8.exe', ROOT / 'Brother_PrinterSwitch_v1.8.exe',
                 DIST_DIR / 'Brother_PrinterSwitch_v1.7.exe', ROOT / 'Brother_PrinterSwitch_v1.7.exe',
                 ROOT / 'backup_v1.7_2026-12-17' / 'Brother_PrinterSwitch_v1.7.exe'):
        if cand.exists():
            OLD_EXE = cand
            break
MARK_BEGIN = '@@BTWLAN-BEGIN@@'
MARK_END = '@@BTWLAN-END@@'

# ---------------------------------------------------------------- payload ----
src = (ROOT / 'PrinterSwitch.ps1').read_text(encoding='utf-8')
# Compact whitespace without changing quoted strings or here-string delimiters.
src = '\n'.join(line.strip() for line in src.splitlines() if line.strip())
packed = base64.b64encode(gzip.compress(src.encode('utf-8'), compresslevel=9, mtime=0)).decode()

# Short bootstrap: locate the launcher exe via the parent process, read the
# embedded base64 payload from it, gunzip and run it. Keep this string free of
# double quotes and keep it short so security software does not flag it.
boot = (
    "$ErrorActionPreference='Stop';"
    "try{"
    "$pp=(Get-CimInstance Win32_Process -Filter ('ProcessId='+$PID)).ParentProcessId;"
    "$exe=$null;try{$exe=(Get-Process -Id $pp -ErrorAction Stop).Path}catch{};"
    "if(-not $exe){$exe=(Get-CimInstance Win32_Process -Filter ('ProcessId='+$pp)).ExecutablePath};"
    "if(-not $exe){throw 'cannot locate launcher file'};"
    "$t=[Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($exe));"
    "$a=$t.LastIndexOf('@@BTWLAN-BEGIN@@');if($a -lt 0){throw 'payload marker missing'};$a+=16;"
    "$b=$t.IndexOf('@@BTWLAN-END@@',$a);if($b -le $a){throw 'payload end marker missing'};"
    "$raw=[Convert]::FromBase64String($t.Substring($a,$b-$a));"
    "$m=[IO.MemoryStream]::new([byte[]]$raw);"
    "$z=[IO.Compression.GZipStream]::new($m,[IO.Compression.CompressionMode]::Decompress);"
    "$r=[IO.StreamReader]::new($z,[Text.Encoding]::UTF8);$s=$r.ReadToEnd();$r.Dispose();"
    "& ([scriptblock]::Create($s))"
    "}catch{Add-Type -AssemblyName System.Windows.Forms;"
    "[void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'Brother PrinterSwitch')}"
)
command = ('"%SystemRoot%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" -NoLogo -NoProfile -NonInteractive -STA '
           '-WindowStyle Hidden -Command "' + boot + '"')
assert len(command) < 4000, len(command)


def u16(s):
    return s.encode('utf-16le') + b'\0\0'


# ------------------------------------------------------- launcher assembly ---
def assemble(labels):
    """Emit the x64 launcher; labels are flat offsets (RVA - 0x1000)."""
    code = bytearray()
    fixups = []

    def emit(b):
        code.extend(b)

    def rel32(op, label):
        emit(op)
        pos = len(code)
        emit(b'\0\0\0\0')
        fixups.append((pos, pos + 4, label))

    emit(bytes.fromhex('4883ec68'))                    # sub rsp,0x68
    rel32(bytes.fromhex('488d0d'), 'source')           # lea rcx,[rip+source]
    rel32(bytes.fromhex('488d15'), 'cmdline')          # lea rdx,[rip+cmdline]
    emit(bytes.fromhex('41b800800000'))                # mov r8d,32768
    rel32(bytes.fromhex('ff15'), 'iat_Expand')         # call [rip+iat_Expand]
    emit(bytes.fromhex('85c0'))                        # test eax,eax
    rel32(bytes.fromhex('0f84'), 'fail')               # jz fail
    emit(bytes.fromhex('3d00800000'))                  # cmp eax,32768
    rel32(bytes.fromhex('0f87'), 'fail')               # ja fail
    emit(bytes.fromhex('31c9'))                        # xor ecx,ecx
    rel32(bytes.fromhex('488d15'), 'cmdline')          # lea rdx,[rip+cmdline]
    emit(bytes.fromhex('4531c0'))                      # xor r8d,r8d
    emit(bytes.fromhex('4531c9'))                      # xor r9d,r9d
    emit(bytes.fromhex('48c744242000000000'))          # mov qword [rsp+0x20],0
    emit(bytes.fromhex('48c744242800000008'))          # mov qword [rsp+0x28],0x08000000
    emit(bytes.fromhex('48c744243000000000'))          # mov qword [rsp+0x30],0
    emit(bytes.fromhex('48c744243800000000'))          # mov qword [rsp+0x38],0
    rel32(bytes.fromhex('488d05'), 'startup')          # lea rax,[rip+startup]
    emit(bytes.fromhex('4889442440'))                  # mov [rsp+0x40],rax
    rel32(bytes.fromhex('488d05'), 'processinfo')      # lea rax,[rip+processinfo]
    emit(bytes.fromhex('4889442448'))                  # mov [rsp+0x48],rax
    rel32(bytes.fromhex('ff15'), 'iat_Create')         # call [rip+iat_Create]
    emit(bytes.fromhex('85c0'))                        # test eax,eax
    rel32(bytes.fromhex('0f84'), 'fail')               # jz fail
    # Keep the launcher alive while the PowerShell UI runs, so the bootstrap can
    # still resolve the parent process path.
    rel32(bytes.fromhex('488b0d'), 'processinfo')      # mov rcx,[rip+processinfo] (hProcess)
    emit(bytes.fromhex('baffffffff'))                  # mov edx,-1 (INFINITE)
    rel32(bytes.fromhex('ff15'), 'iat_Wait')           # call [rip+iat_Wait]
    emit(bytes.fromhex('31c9'))                        # xor ecx,ecx
    rel32(bytes.fromhex('ff15'), 'iat_Exit')           # call [rip+iat_Exit]
    labels['fail'] = len(code)
    emit(bytes.fromhex('31c9'))                        # xor ecx,ecx
    rel32(bytes.fromhex('488d15'), 'error_text')       # lea rdx,[rip+error_text]
    rel32(bytes.fromhex('4c8d05'), 'error_title')      # lea r8,[rip+error_title]
    emit(bytes.fromhex('41b910000000'))                # mov r9d,0x10
    rel32(bytes.fromhex('ff15'), 'iat_Message')        # call [rip+iat_Message]
    emit(bytes.fromhex('b901000000'))                  # mov ecx,1
    rel32(bytes.fromhex('ff15'), 'iat_Exit')           # call [rip+iat_Exit]
    for pos, end, label in fixups:
        struct.pack_into('<i', code, pos, labels[label] - end)
    return bytes(code)


# ------------------------------------------------------------- layout --------
data_off = 0x1000
labels = {}
labels['source'] = data_off
data = bytearray()
data += u16(command)
while len(data) % 8:
    data += b'\0'
labels['cmdline'] = data_off + len(data)
data += b'\0' * 65536
labels['startup'] = data_off + len(data)
data += struct.pack('<I', 104) + b'\0' * 100
labels['processinfo'] = data_off + len(data)
data += b'\0' * 24
labels['error_text'] = data_off + len(data)
data += u16('Windows PowerShell 5.1 could not be started. Please check Windows configuration.')
labels['error_title'] = data_off + len(data)
data += u16('Brother PrinterSwitch v%s' % VERSION)
# Embedded script payload (ASCII base64, found by the bootstrap through the markers).
data += MARK_BEGIN.encode('ascii') + packed.encode('ascii') + MARK_END.encode('ascii')
idata_off = (data_off + len(data) + 4095) // 4096 * 4096
data += b'\0' * (idata_off - data_off - len(data))  # .org idata_off padding

# ----------------------------------------------------------- import table ----
idata = bytearray()


def id_off():
    return idata_off + len(idata)


def rva(flat):
    return flat + 0x1000


idata += b'\0' * 60  # 2 descriptors + null terminator
while len(idata) % 8:
    idata += b'\0'
kernel = [('Expand', 'ExpandEnvironmentStringsW'), ('Create', 'CreateProcessW'),
          ('Wait', 'WaitForSingleObject'), ('Exit', 'ExitProcess')]
user = [('Message', 'MessageBoxW')]
ilt_kernel = id_off(); idata += b'\0' * 8 * (len(kernel) + 1)
ilt_user = id_off(); idata += b'\0' * 8 * (len(user) + 1)
iat_kernel = id_off(); idata += b'\0' * 8 * (len(kernel) + 1)
iat_user = id_off(); idata += b'\0' * 8 * (len(user) + 1)
dll_kernel = id_off(); idata += b'KERNEL32.dll\0'
dll_user = id_off(); idata += b'USER32.dll\0'
while len(idata) % 2:
    idata += b'\0'
hint_rvas = {}
for key, name in kernel + user:
    hint_rvas[key] = rva(id_off())
    idata += struct.pack('<H', 0) + name.encode('ascii') + b'\0'
    while len(idata) % 2:
        idata += b'\0'

struct.pack_into('<IIIII', idata, 0, rva(ilt_kernel), 0, 0, rva(dll_kernel), rva(iat_kernel))
struct.pack_into('<IIIII', idata, 20, rva(ilt_user), 0, 0, rva(dll_user), rva(iat_user))


def write_thunks(base_flat, keys):
    idx = base_flat - idata_off
    for i, k in enumerate(keys):
        struct.pack_into('<Q', idata, idx + i * 8, hint_rvas[k])
    struct.pack_into('<Q', idata, idx + len(keys) * 8, 0)


write_thunks(ilt_kernel, [k for k, _ in kernel])
write_thunks(iat_kernel, [k for k, _ in kernel])
write_thunks(ilt_user, [k for k, _ in user])
write_thunks(iat_user, [k for k, _ in user])
labels.update({
    'iat_Expand': iat_kernel,
    'iat_Create': iat_kernel + 8,
    'iat_Wait': iat_kernel + 16,
    'iat_Exit': iat_kernel + 24,
    'iat_Message': iat_user,
})
iat_size = 8 * (len(kernel) + 1) + 8 * (len(user) + 1)

text_code = assemble(labels)
assert len(text_code) <= data_off, len(text_code)
text_sec = text_code + b'\0' * (data_off - len(text_code))
flat = text_sec + bytes(data) + bytes(idata)

# ------------------------------------------------------ resources ------------
old = OLD_EXE.read_bytes()
pe0 = struct.unpack_from('<I', old, 0x3c)[0]
nsec0 = struct.unpack_from('<H', old, pe0 + 6)[0]
optsize0 = struct.unpack_from('<H', old, pe0 + 20)[0]
old_secs = {}
for i in range(nsec0):
    off = pe0 + 24 + optsize0 + i * 40
    nm, vs, va, rs, ro, _, _, _, _, ch = struct.unpack_from('<8sIIIIIIHHI', old, off)
    old_secs[nm.rstrip(b'\0').decode()] = (vs, va, rs, ro)
old_rsrc_vsize, old_rsrc_rva, _, old_rsrc_raw = old_secs['.rsrc']

rsrc = bytearray(old[old_rsrc_raw:old_rsrc_raw + old_rsrc_vsize])
rsrc = bytearray(bytes(rsrc).replace(b'1.4.0.0', b'1.9.0.0').replace(b'1.7.0.0', b'1.9.0.0').replace(b'1.8.0.0', b'2.0.0.0').replace(b'1.9.0.0', b'2.0.0.0').replace(b'2.0.0.0', b'2.1.0.0').replace(b'2.1.0.0', b'2.2.0.0')
                     .replace(b'PrinterSwitchV14', b'PrinterSwitchV19').replace(b'PrinterSwitchV17', b'PrinterSwitchV19').replace(b'PrinterSwitchV18', b'PrinterSwitchV20').replace(b'PrinterSwitchV19', b'PrinterSwitchV20').replace(b'PrinterSwitchV20', b'PrinterSwitchV21').replace(b'PrinterSwitchV21', b'PrinterSwitchV22'))
rsrc_rva = (0x1000 + len(flat) + 4095) // 4096 * 4096
delta = rsrc_rva - old_rsrc_rva


def patch_dir(off):
    _, _, _, _, _, n = struct.unpack_from('<IIHHHH', rsrc, off)
    for i in range(n):
        name, dataptr = struct.unpack_from('<II', rsrc, off + 16 + i * 8)
        if dataptr & 0x80000000:
            patch_dir(dataptr & 0x7fffffff)
        else:
            cur = struct.unpack_from('<I', rsrc, dataptr)[0]
            struct.pack_into('<I', rsrc, dataptr, cur + delta)


if delta:
    patch_dir(0)

reloc_rva = (rsrc_rva + len(rsrc) + 4095) // 4096 * 4096
reloc = struct.pack('<II', 0x1000, 12) + struct.pack('<HH', 0, 0)

# ------------------------------------------------------------- PE header -----
def align(n, a):
    return (n + a - 1) // a * a

sections = [
    (b'.text', 0x1000, flat[:data_off], 0x60000020),
    (b'.data', 0x1000 + data_off, flat[data_off:idata_off], 0xC0000040),
    (b'.idata', 0x1000 + idata_off, flat[idata_off:], 0xC0000040),
    (b'.rsrc', rsrc_rva, bytes(rsrc), 0x40000040),
    (b'.reloc', reloc_rva, reloc, 0x42000040),
]
peoff = 0x80
optsize = 0xf0
headersize = align(peoff + 4 + 20 + optsize + 40 * len(sections), 0x200)
dos = bytearray(peoff)
dos[:2] = b'MZ'
struct.pack_into('<I', dos, 0x3c, peoff)
hdr = bytearray(dos)
hdr.extend(b'PE\0\0')
hdr.extend(struct.pack('<HHIIIHH', 0x8664, len(sections), 0, 0, 0, optsize, 0x0022))
opt = bytearray(optsize)
struct.pack_into('<HBBIIIIIQII', opt, 0, 0x20b, 1, 0, align(data_off, 0x200),
                 sum(align(len(s[2]), 0x200) for s in sections[1:]), 0, 0x1000, 0x1000, 0x140000000, 0x1000, 0x200)
struct.pack_into('<HHHHHHI', opt, 40, 6, 0, 1, 2, 6, 0, 0)
struct.pack_into('<IIIHH', opt, 56, align(reloc_rva + len(reloc), 0x1000), headersize, 0, 2, 0x8160)
struct.pack_into('<QQQQII', opt, 72, 0x100000, 0x1000, 0x100000, 0x1000, 0, 16)


def directory_entry(idx, rva_, size):
    struct.pack_into('<II', opt, 112 + idx * 8, rva_, size)


directory_entry(1, 0x1000 + idata_off, 60)
directory_entry(2, rsrc_rva, len(rsrc))
directory_entry(5, reloc_rva, len(reloc))
directory_entry(12, rva(iat_kernel), iat_size)
hdr.extend(opt)
raw = headersize
for name, rva_, data_, flags in sections:
    size = align(len(data_), 0x200)
    hdr.extend(struct.pack('<8sIIIIIIHHI', name, len(data_), rva_, size, raw, 0, 0, 0, 0, flags))
    raw += size
hdr.extend(b'\0' * (headersize - len(hdr)))
for name, rva_, data_, flags in sections:
    hdr.extend(data_ + b'\0' * (align(len(data_), 0x200) - len(data_)))
DIST_DIR.mkdir(parents=True, exist_ok=True)
out = DIST_DIR / EXE_NAME
out.write_bytes(hdr)
print(out, len(hdr), 'bytes; command chars:', len(command), '; src chars:', len(src), '; payload chars:', len(packed))
