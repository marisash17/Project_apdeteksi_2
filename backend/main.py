"""Backend FastAPI untuk riwayat deteksi APD (MySQL)."""
import os
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from typing import Optional

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, Header, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy import Boolean, DateTime, Integer, String, create_engine, select, text
from sqlalchemy.orm import (
    DeclarativeBase,
    Mapped,
    Session,
    mapped_column,
    sessionmaker,
)

from logic import hitung_status

# Baca file .env (harus sebelum os.getenv)
load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./local.db")
API_KEY = ""  # SEMENTARA untuk tes. Asli: os.getenv("API_KEY", "")

_args = {"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {}
engine = create_engine(DATABASE_URL, pool_pre_ping=True, connect_args=_args)
SessionLocal = sessionmaker(bind=engine, autoflush=False)


def _sekarang() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


class Base(DeclarativeBase):
    pass


class Riwayat(Base):
    __tablename__ = "riwayat_deteksi"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    waktu: Mapped[datetime] = mapped_column(DateTime, default=_sekarang, index=True)
    lokasi: Mapped[str] = mapped_column(String(100), default="Lingkungan Praktik")
    apron: Mapped[bool] = mapped_column(Boolean, default=False)
    sepatu: Mapped[bool] = mapped_column(Boolean, default=False)
    kacamata: Mapped[bool] = mapped_column(Boolean, default=False)
    sarung_tangan: Mapped[bool] = mapped_column(Boolean, default=False)
    helm_las: Mapped[bool] = mapped_column(Boolean, default=False)
    status: Mapped[str] = mapped_column(String(20))


class DeteksiIn(BaseModel):
    lokasi: str = Field("Lingkungan Praktik", max_length=100)
    apron: bool = False
    sepatu: bool = False
    kacamata: bool = False
    sarung_tangan: bool = False
    helm_las: bool = False


class DeteksiOut(DeteksiIn):
    model_config = ConfigDict(from_attributes=True)
    id: int
    status: str
    waktu: datetime

    @field_validator("waktu")
    @classmethod
    def tandai_utc(cls, v: datetime) -> datetime:
        # Di database tersimpan UTC tanpa zona, tandai agar Flutter tidak salah jam
        return v.replace(tzinfo=timezone.utc)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def cek_kunci(x_api_key: Optional[str] = Header(default=None)):
    """Kalau API_KEY diisi di .env, request data wajib membawa header X-API-Key."""
    if API_KEY and x_api_key != API_KEY:
        raise HTTPException(status_code=401, detail="API key salah atau tidak ada")


@asynccontextmanager
async def lifespan(_: FastAPI):
    print(f"Database yang dipakai: {engine.url.render_as_string(hide_password=True)}")
    try:
        Base.metadata.create_all(engine)
    except Exception as e:  # database belum siap: server tetap hidup
        print(f"Gagal membuat tabel: {e}")
    yield


app = FastAPI(title="API Deteksi APD", lifespan=lifespan)

# Supaya Flutter Web di laptop bisa mengakses API
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
def root():
    return {"message": "API Deteksi APD jalan", "docs": "/docs"}


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/health/db")
def health_db(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
    except Exception as e:
        print(f"Gagal konek database: {e}")
        raise HTTPException(status_code=503, detail="Database tidak terhubung")
    return {"status": "ok", "database": "terhubung", "jenis": engine.dialect.name}


@app.post("/deteksi", response_model=DeteksiOut, status_code=201,
          dependencies=[Depends(cek_kunci)])
def simpan_deteksi(data: DeteksiIn, db: Session = Depends(get_db)):
    baris = Riwayat(
        **data.model_dump(),
        status=hitung_status(
            data.apron, data.sepatu, data.sarung_tangan, data.kacamata, data.helm_las
        ),
    )
    db.add(baris)
    db.commit()
    db.refresh(baris)
    return baris


@app.get("/deteksi", response_model=list[DeteksiOut],
         dependencies=[Depends(cek_kunci)])
def daftar_deteksi(
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    db: Session = Depends(get_db),
):
    q = select(Riwayat).order_by(Riwayat.waktu.desc()).limit(limit).offset(offset)
    return db.scalars(q).all()


@app.get("/deteksi/{item_id}", response_model=DeteksiOut,
         dependencies=[Depends(cek_kunci)])
def detail_deteksi(item_id: int, db: Session = Depends(get_db)):
    baris = db.get(Riwayat, item_id)
    if baris is None:
        raise HTTPException(status_code=404, detail="Data tidak ditemukan")
    return baris


@app.delete("/deteksi/{item_id}", status_code=204,
            dependencies=[Depends(cek_kunci)])
def hapus_deteksi(item_id: int, db: Session = Depends(get_db)):
    baris = db.get(Riwayat, item_id)
    if baris is None:
        raise HTTPException(status_code=404, detail="Data tidak ditemukan")
    db.delete(baris)
    db.commit()