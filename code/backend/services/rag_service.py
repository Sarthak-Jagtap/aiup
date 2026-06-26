import os
import faiss
import numpy as np
from PyPDF2 import PdfReader
from sentence_transformers import SentenceTransformer
import google.generativeai as genai

class DocumentIntelligence:
    def __init__(self):
        # Local open-source model for embeddings
        try:
            self.embedder = SentenceTransformer('all-MiniLM-L6-v2')
            self.embedder_loaded = True
        except Exception as e:
            print(f"Failed to load sentence transformer: {e}")
            self.embedder_loaded = False
            
        # Optional LLM for answer generation
        self.gemini_api_key = os.getenv("GEMINI_API_KEY", "")
        if self.gemini_api_key:
            genai.configure(api_key=self.gemini_api_key)
            self.llm = genai.GenerativeModel('gemini-1.5-flash')
        else:
            self.llm = None
            
        # In-memory FAISS index and chunks (for prototype)
        self.dimension = 384 # Output dimension of all-MiniLM-L6-v2
        self.index = faiss.IndexFlatL2(self.dimension)
        self.chunks = []
        
    def process_pdf(self, file_path: str):
        """Extract text, chunk, embed, and store in FAISS."""
        # 1. Parse PDF
        text = ""
        try:
            reader = PdfReader(file_path)
            for page in reader.pages:
                text += page.extract_text() + "\n"
        except Exception as e:
            return f"Error reading PDF: {e}"
            
        if not text.strip():
            return "No text found in PDF."
            
        # 2. Chunking
        chunk_size = 500
        words = text.split()
        new_chunks = [' '.join(words[i:i+chunk_size]) for i in range(0, len(words), chunk_size)]
        
        # 3. Embeddings & Vector DB
        if self.embedder_loaded and new_chunks:
            embeddings = self.embedder.encode(new_chunks)
            self.index.add(np.array(embeddings).astype('float32'))
            self.chunks.extend(new_chunks)
            
        return f"Successfully processed document into {len(new_chunks)} chunks."

    def query_document(self, query: str, top_k: int = 3) -> str:
        """Retrieve relevant chunks and generate answer."""
        if not self.embedder_loaded or self.index.ntotal == 0:
            return "Document index is empty or embedder not loaded."
            
        # 1. Embed query
        query_vector = self.embedder.encode([query])
        
        # 2. Retrieval
        distances, indices = self.index.search(np.array(query_vector).astype('float32'), top_k)
        
        retrieved_texts = []
        for idx in indices[0]:
            if idx != -1 and idx < len(self.chunks):
                retrieved_texts.append(self.chunks[idx])
                
        context = "\n\n".join(retrieved_texts)
        
        # 3. Answer Generation
        if self.llm:
            prompt = f"Answer the query based strictly on the provided context.\n\nContext:\n{context}\n\nQuery: {query}"
            try:
                response = self.llm.generate_content(prompt)
                return response.text
            except Exception as e:
                return f"LLM Error: {e}\n\nContext found: {context[:200]}..."
        else:
            return f"(Simulated LLM Answer)\nContext found:\n{context[:500]}..."

    def extract_structured_fields(self) -> dict:
        """Extract specific fields for underwriting."""
        val_query = "What is the estimated property value or purchase price?"
        type_query = "What is the construction type or building material used?"
        
        return {
            "property_value_context": self.query_document(val_query, top_k=1),
            "construction_type_context": self.query_document(type_query, top_k=1)
        }
