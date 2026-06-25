import os
import requests
from dotenv import load_dotenv

# Load environment variables dari file .env
load_dotenv()

# Ambil API key dari environment variable GEMINI_API_KEY
API_KEY = os.getenv("GEMINI_API_KEY")
if not API_KEY:
    print("❌ Error: GEMINI_API_KEY tidak ditemukan di environment variables atau file .env")
    print("Pastikan Anda telah membuat file .env di folder solver_backend/ dengan isi:")
    print("GEMINI_API_KEY=AQ.xxxxxxx")
    exit(1)

url = f"https://generativelanguage.googleapis.com/v1beta/models?key={API_KEY}"

print("🔍 Menginterogasi server Google...")
try:
    response = requests.get(url)
    data = response.json()

    print("\n✅ Daftar Model yang BISA kamu pakai:")
    for model in data.get('models', []):
        # Kita hanya saring model yang mendukung fitur "generateContent" (jawab soal & baca foto)
        if 'generateContent' in model.get('supportedGenerationMethods', []):
            # Memotong teks 'models/' di depannya agar namanya bersih
            nama_bersih = model['name'].replace('models/', '')
            print(f"👉 {nama_bersih}")
except Exception as e:
    print(f"Gagal mengambil data: {e}")