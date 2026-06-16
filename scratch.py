import zipfile
import xml.etree.ElementTree as ET

def extract_text_from_docx(docx_path):
    text_runs = []
    with zipfile.ZipFile(docx_path) as z:
        xml_content = z.read('word/document.xml')
        root = ET.fromstring(xml_content)
        for elem in root.iter():
            if elem.tag.endswith('}t'):
                if elem.text:
                    text_runs.append(elem.text)
            elif elem.tag.endswith('}p'):
                text_runs.append('\n')
    return "".join(text_runs)

print(extract_text_from_docx('/home/king-kahtras/Projects/BE_Project/aiup/docs/ProjectDocuments/SynposisFinal.docx'))
