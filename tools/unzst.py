"""unpacks the .zst that pakx.py leaves where K's PC has no zstandard: python3 unzst.py <folder>"""
import zstandard,sys,os
for r,_,fs in os.walk(sys.argv[1]):
    for f in fs:
        if f.endswith('.zst'):
            p=os.path.join(r,f); d=open(p,'rb').read(); open(p[:-4],'wb').write(zstandard.ZstdDecompressor().decompressobj().decompress(d)); os.remove(p)
