import pytesseract
from PIL import Image, ImageEnhance

try:
    img_path = "uploads/temp/siddharth.jpeg"
    img = Image.open(img_path)
    
    # Process 1: Default
    text1 = pytesseract.image_to_string(img)
    
    # Process 2: Grayscale and PSM 11
    img_gray = img.convert('L')
    text2 = pytesseract.image_to_string(img_gray, config='--psm 11')
    
    # Process 3: Contrast enhancement and PSM 4
    enhancer = ImageEnhance.Contrast(img_gray)
    img_contrast = enhancer.enhance(2.0)
    text3 = pytesseract.image_to_string(img_contrast, config='--psm 6')

    with open("ocr_output.txt", "w") as f:
        f.write("--- DEFAULT ---\n" + text1 + "\n")
        f.write("--- GRAY + PSM 11 ---\n" + text2 + "\n")
        f.write("--- CONTRAST + PSM 6 ---\n" + text3 + "\n")
    print("OCR extraction successful.")
except Exception as e:
    print(f"Error: {e}")
