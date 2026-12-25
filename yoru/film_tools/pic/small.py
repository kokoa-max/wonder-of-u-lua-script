import sys; from PIL import Image
im = Image.open(sys.argv[1]).convert('RGB'); w = int(sys.argv[3]) if len(sys.argv) > 3 else 1920; im.resize((w, w * 9 // 16), Image.LANCZOS).save(sys.argv[2])
