from dotenv import load_dotenv
load_dotenv()
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from routes import cases
from fastapi.middleware.cors import CORSMiddleware
from models.database import engine, Base
from models import case  # Ensure models are imported so Base knows about them

# Create database tables
Base.metadata.create_all(bind=engine)

app = FastAPI()

# Enable CORS for Flutter web/mobile access [cite: 1]
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    return JSONResponse(
        status_code=500,
        content={"message": "An internal server error occurred.", "details": str(exc)},
    )

app.include_router(cases.router)

@app.get("/")
def read_root():
    return {"message": "AIUP Backend is running"}
