"""Build a Wwise PCM WEM (16-bit, WAVE_FORMAT_EXTENSIBLE as Wwise writes it) from raw s16le samples."""
import struct
def pcm_wem(pcm, rate=48000, ch=1):
    mask = {1: 0x4, 2: 0x3}[ch]
    fmt = struct.pack('<HHIIHHHHI', 0xFFFE, ch, rate, rate * 2 * ch, 2 * ch, 16, 6, 16, mask)
    body = b'WAVE' + b'fmt ' + struct.pack('<I', len(fmt)) + fmt + b'data' + struct.pack('<I', len(pcm)) + pcm
    if len(pcm) & 1: body += b'\0'
    return b'RIFF' + struct.pack('<I', len(body)) + body
