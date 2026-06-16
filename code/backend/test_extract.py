import fitz
import sys

def extract_text(file_path):
    extracted_text = ""
    try:
        doc = fitz.open(file_path)
        for page in doc:
            extracted_text += page.get_text()
    except Exception as e:
        print("Error:", e)
    return extracted_text

print("---- Sarthak Jagtap ID Proof.pdf ----")
print(repr(extract_text("uploads/temp/Sarthak Jagtap ID Proof.pdf")))

print("\n---- Sarthak Jagtap Gov ID Adhar Card.pdf ----")
print(repr(extract_text("uploads/temp/Sarthak Jagtap Gov ID Adhar Card.pdf")))

print("\n---- adhar.jpg ----")
import pytesseract
from PIL import Image
try:
    print(repr(pytesseract.image_to_string(Image.open("uploads/temp/adhar.jpg"))))
except Exception as e:
    print("Error:", e)
