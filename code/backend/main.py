from fastapi import FastAPI
from routes import cases
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI()

# Enable CORS for Flutter web/mobile access [cite: 1]
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(cases.router)

@app.get("/")
def read_root():
    return {"message": "AIUP Backend is running"}
