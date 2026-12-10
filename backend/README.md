# Backend APD (FastAPI + MySQL)

Jalankan lokal tanpa Docker (memakai SQLite):

    cd backend
    python -m venv .venv
    .venv\Scripts\activate
    pip install -r requirements.txt -r requirements-dev.txt
    uvicorn main:app --reload
    pytest -q

Dokumentasi API: http://localhost:8000/docs
