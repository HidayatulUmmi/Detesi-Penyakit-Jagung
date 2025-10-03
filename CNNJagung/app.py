import os
import json
import logging
import uuid
from datetime import datetime
from functools import wraps

import bcrypt
import mysql.connector
import numpy as np
from PIL import Image, UnidentifiedImageError
from dotenv import load_dotenv
from flask import Flask, jsonify, request, send_from_directory
from flask_cors import CORS
from flask_jwt_extended import (
    JWTManager, create_access_token, get_jwt_identity,
    jwt_required, verify_jwt_in_request
)
from tensorflow.keras.models import load_model
from werkzeug.utils import secure_filename

env_path = os.path.join(os.path.dirname(__file__), '.env')
load_dotenv(dotenv_path=env_path)

app = Flask(__name__)
CORS(app)
logging.basicConfig(level=logging.INFO)

jwt_secret = os.getenv("JWT_SECRET_KEY", "fallback_dev_secret_key")
app.config["JWT_SECRET_KEY"] = jwt_secret
jwt = JWTManager(app)

db_config = {
    'host': 'localhost',
    'user': 'root',
    'password': '',
    'database': 'db_riwayat'
}

try:
    model_path = 'model_mobilenet/best_model.h5'
    label_map_path = 'model_mobilenet/label_map.json'
    model = load_model(model_path)
    target_size = model.input_shape[1:3]
    with open(label_map_path, 'r') as f:
        label_map = json.load(f)
    classes = sorted(label_map, key=label_map.get)
    app.logger.info("Model dan label berhasil dimuat.")
except Exception as e:
    app.logger.error(f"Gagal memuat model atau label: {e}")
    model = None

ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg'}

def get_db_connection():
    try:
        return mysql.connector.connect(**db_config)
    except mysql.connector.Error as err:
        app.logger.error(f"Kesalahan koneksi DB: {err}")
        return None

def get_description(label):
    info = {
                "Bercak daun": {
                    "desc": "Penyakit bercak abu (Northern Corn Leaf Blight/NCLB), disebabkan oleh jamur Exserohilum turcicum. Penyakit ini menyebabkan daun tidak produktif. Gejala awal berupa bercak oval memanjang (eliptis) hingga lonjong, berukuran 2.5-15 cm, berwarna hijau pucat hingga abu-abu kehijauan, seringkali dengan pusat coklat gelap. Bercak ini umumnya muncul pertama pada daun bagian bawah dan dapat menyatu membentuk area nekrotik yang luas, membuat daun tampak seperti terbakar. Pada kondisi lembap, permukaan lesi mungkin tertutup massa spora keabu-abuan. Penyakit ini dapat menurunkan efisiensi fotosintesis dan menyebabkan kematian dini daun, berpotensi mengurangi hasil panen 30-50% pada varietas rentan.",
                    "pestisida": "Gunakan fungisida yang mengandung *Propiconazole* (contoh: Tilt 250EC) atau *Tebuconazole* (contoh: Folicur 250EC) saat bercak pertama muncul. Untuk pengendalian yang lebih komprehensif, terapkan juga rotasi tanaman (2-3 tahun dengan tanaman non-inang), sanitasi lahan, dan gunakan varietas jagung yang resisten. Pastikan jarak tanam optimal untuk sirkulasi udara yang baik. Fungisida golongan strobilurin (misalnya Azoxystrobin) dan triazole (misalnya Difenoconazole) juga efektif."
                },
                "Daun sehat": {
                    "desc": "Daun sehat tanpa gejala penyakit. Ciri-cirinya adalah berwarna hijau cerah (sesuai varietas), turgor baik, tidak menunjukkan perubahan warna abnormal, bercak, atau lesi. Daun sehat memiliki kapasitas fotosintesis penuh, krusial untuk pertumbuhan tanaman dan produksi biji yang optimal.",
                    "pestisida": "Tidak perlu pestisida. Untuk menjaga kesehatan daun, fokus pada praktik budidaya yang baik: pemupukan berimbang, manajemen air yang tepat (hindari kekeringan atau genangan), pengendalian gulma secara rutin, dan penggunaan benih bersertifikat serta bebas penyakit."
                },
                "Hawar daun": {
                    "desc": "Hawar daun (Southern Corn Leaf Blight/SCLB), disebabkan oleh jamur Bipolaris maydis. Penyakit ini menyebabkan bercak coklat dan kematian daun. Gejala khas berupa lesi berbentuk elips hingga memanjang, berwarna coklat kehijauan hingga coklat kemerahan, seringkali dengan pinggiran yang lebih gelap dan halo kuning yang tidak jelas. Lesi dapat dimulai dari ujung atau tepi daun dan menyatu hingga menyebabkan seluruh daun mengering dengan cepat. Penyakit ini sangat merugikan karena mengurangi luas permukaan daun yang berfotosintesis, mengganggu pengisian biji, dan dapat menyebabkan penurunan hasil signifikan.",
                    "pestisida": "Gunakan fungisida seperti *Amistar Top* (mengandung Azoxystrobin + Difenoconazole) atau *Antracol* (mengandung Propineb). Fungisida lain yang mengandung *Mancozeb* atau Chlorothalonil juga efektif. Strategi pengendalian lain meliputi penanaman varietas toleran/resisten, rotasi tanaman, dan pengolahan tanah untuk mengurangi inokulum jamur. Aplikasi fungisida sebaiknya dilakukan secara preventif atau pada tahap awal infeksi."
                },
                "Karat daun": {
                    "desc": "Karat daun jagung (Common Rust), disebabkan oleh jamur Puccinia sorghi. Penyakit ini ditandai dengan bintik kuning kecoklatan hingga oranye. Gejala spesifiknya adalah munculnya pustula (benjolan kecil) berbentuk oval hingga memanjang, berwarna oranye hingga coklat kemerahan, yang tersebar di kedua sisi daun (lebih banyak di permukaan atas). Pustula ini akan pecah dan melepaskan spora berwarna karat seperti bubuk. Pada infeksi parah, daun bisa menguning dan mengering prematur, terutama daun bagian bawah. Karat daun dapat secara signifikan menurunkan efisiensi fotosintesis dan berpotensi mengurangi hasil panen jika infeksi terjadi pada tahap kritis pertumbuhan tanaman.",
                    "pestisida": "Gunakan fungisida yang mengandung *Difenoconazole* (contoh: Score 250EC) atau *Mancozeb* (contoh: Dithane M-45). Fungisida golongan strobilurin juga efektif. Pengendalian paling efektif adalah dengan menanam varietas jagung yang resisten terhadap karat daun. Selain itu, menyesuaikan waktu tanam untuk menghindari periode puncak penyebaran spora karat juga dapat membantu."
                },
                "bukan daun jagung": {
                    "desc": "Kategori ini mengindikasikan bahwa gambar yang diunggah bukanlah citra daun jagung yang valid. Ini bisa karena gambar buram, objek yang tidak relevan (tanaman lain, benda mati), atau latar belakang yang terlalu mengganggu. Sistem tidak dapat mengidentifikasi objek sebagai daun jagung.",
                    "pestisida": "Tidak berlaku, karena objek yang dianalisis bukan daun jagung. Pengguna perlu mengunggah gambar daun jagung yang jelas dan fokus untuk analisis penyakit."
                }
    }
    data = info.get(label)
    return f"{data['desc']}\nRekomendasi: {data['pestisida']}" if data else 'Label tidak dikenali.'

def admin_required():
    def wrapper(fn):
        @wraps(fn)
        def decorator(*args, **kwargs):
            verify_jwt_in_request()
            claims = json.loads(get_jwt_identity())
            if claims.get('role') == 'admin':
                return fn(*args, **kwargs)
            return jsonify(error="Hanya admin yang diizinkan"), 403
        return decorator
    return wrapper

@app.route('/register', methods=['POST'])
def register():
    data = request.get_json()
    username = data.get('username')
    email = data.get('email')
    password = data.get('password')
    nama_lengkap = data.get('nama_lengkap')

    if not all([username, email, password, nama_lengkap]):
        return jsonify({"error": "Semua field wajib diisi"}), 400

    hashed_password = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')

    conn = get_db_connection()
    if not conn:
        return jsonify({"error": "Layanan database tidak tersedia"}), 503

    try:
        cursor = conn.cursor()
        query = "INSERT INTO users (username, email, password_hash, nama_lengkap) VALUES (%s, %s, %s, %s)"
        cursor.execute(query, (username, email, hashed_password, nama_lengkap))
        conn.commit()
        return jsonify({"message": "Registrasi berhasil."}), 201
    except mysql.connector.Error as err:
        if err.errno == 1062:
            return jsonify({"error": "Username/email sudah terdaftar"}), 409
        return jsonify({"error": "Registrasi gagal"}), 500
    finally:
        if conn.is_connected():
            cursor.close()
            conn.close()

@app.route('/login', methods=['POST'])
def login():
    data = request.get_json()
    username_or_email = data.get('username')
    password = data.get('password')

    if not all([username_or_email, password]):
        return jsonify({"error": "Username/email dan password wajib diisi"}), 400

    conn = get_db_connection()
    if not conn:
        return jsonify({"error": "Layanan database tidak tersedia"}), 503

    try:
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM users WHERE username = %s OR email = %s", (username_or_email, username_or_email))
        user = cursor.fetchone()

        if user and bcrypt.checkpw(password.encode('utf-8'), user['password_hash'].encode('utf-8')):
            identity = json.dumps({'id': user['id'], 'role': user['role']})
            token = create_access_token(identity=identity)
            return jsonify({
                "access_token": token,
                "user": {
                    "id": user['id'],
                    "username": user['username'],
                    "email": user['email'],
                    "role": user['role'],
                    "nama_lengkap": user['nama_lengkap']
                }
            }), 200

        return jsonify({"error": "Username/email atau password salah"}), 401
    except Exception as e:
        return jsonify({"error": "Kesalahan server saat login"}), 500
    finally:
        if conn.is_connected():
            cursor.close()
            conn.close()

@app.route('/predict', methods=['POST'])
@jwt_required()
def predict():
    print("=== DEBUG MULAI ===")
    print("request.method:", request.method)
    print("request.content_type:", request.content_type)
    print("request.files:", request.files)
    print("request.form:", request.form)
    print("=== DEBUG SELESAI ===")

    if not model:
        return jsonify({'error': 'Model belum tersedia'}), 503

    current_user = json.loads(get_jwt_identity())
    user_id = current_user['id']

    prediction_type = request.form.get('type', 'image')
    file = request.files.get('image')

    if not file or not file.filename:
        return jsonify({'error': 'Tidak ada file yang dikirim'}), 422

    try:
        filename = secure_filename(file.filename)
        ext = os.path.splitext(filename)[1].lower()

        if prediction_type == 'image' or ext in ['.jpg', '.jpeg', '.png']:
            img = Image.open(file.stream).convert('RGB')
            resized = img.resize(target_size)
            arr = np.expand_dims(np.array(resized).astype(np.float32) / 255.0, axis=0)
            preds = model.predict(arr)
            confidence = float(np.max(preds))
            predicted_class_index = np.argmax(preds)
            predicted_class = classes[predicted_class_index]
        else:
            return jsonify({'error': f'Format {ext} tidak didukung'}), 422

        file.stream.seek(0)
        unique_name = f"{uuid.uuid4().hex}_{filename}"
        upload_dir = 'uploaded'
        os.makedirs(upload_dir, exist_ok=True)
        filepath = os.path.join(upload_dir, unique_name)
        file.save(filepath)

        conn = get_db_connection()
        if conn:
            try:
                with conn.cursor() as cursor:
                    now = datetime.now()
                    # Store relative path for imageUrl
                    # Note: We are storing 'uploaded/unique_name_filename.ext'
                    cursor.execute("""
                        INSERT INTO history (imageUrl, prediction, confidence, date, user_id)
                        VALUES (%s, %s, %s, %s, %s)
                    """, (filepath, predicted_class, confidence, now, user_id))
                    conn.commit()
            finally:
                conn.close()

        return jsonify({
            'class': predicted_class,
            'confidence': round(confidence * 100, 2),
            'description': get_description(predicted_class)
        }), 200

    except UnidentifiedImageError:
        return jsonify({'error': 'File bukan gambar yang valid'}), 400
    except Exception as e:
        print("[ERROR] Exception:", e)
        return jsonify({'error': 'Terjadi kesalahan saat memproses data'}), 500

@app.route('/riwayat', methods=['GET'])
@jwt_required()
def get_user_riwayat():
    current_user = json.loads(get_jwt_identity())
    user_id = current_user['id']
    conn = get_db_connection()
    if not conn:
        return jsonify({"error": "DB tidak tersedia"}), 503

    try:
        cursor = conn.cursor(dictionary=True)
        cursor.execute(
            "SELECT id, prediction AS nama_penyakit, ROUND(confidence * 100, 2) AS confidence, date AS waktu, imageUrl FROM history WHERE user_id = %s ORDER BY date DESC",
            (user_id,)
        )
        results = cursor.fetchall()

        for row in results:
            if row.get('waktu') and isinstance(row['waktu'], datetime):
                row['waktu'] = row['waktu'].isoformat()
            
            row['deskripsi'] = get_description(row['nama_penyakit'])
            
        return jsonify(results)
    finally:
        cursor.close()
        conn.close()

@app.route('/riwayat/all', methods=['GET'])
@admin_required()
def get_all_riwayat():
    conn = get_db_connection()
    if not conn:
        return jsonify({"error": "DB tidak tersedia"}), 503

    try:
        cursor = conn.cursor(dictionary=True)
        cursor.execute("""
            SELECT h.id, h.prediction AS nama_penyakit, ROUND(h.confidence * 100, 2) AS confidence, h.date AS waktu,
                   h.imageUrl, u.username, u.nama_lengkap
            FROM history h
            LEFT JOIN users u ON h.user_id = u.id
            ORDER BY h.date DESC
        """)
        results = cursor.fetchall()
        
        for row in results:
            if row.get('waktu') and isinstance(row['waktu'], datetime):
                row['waktu'] = row['waktu'].isoformat()
                
            row['deskripsi'] = get_description(row['nama_penyakit'])

        return jsonify(results)
    finally:
        cursor.close()
        conn.close()

@app.route('/users', methods=['GET'])
@admin_required() 
def get_all_users():
    conn = get_db_connection()
    if not conn:
        return jsonify({"error": "Layanan database tidak tersedia"}), 503

    try:
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT id, username, email, nama_lengkap, role FROM users ORDER BY username ASC")
        users_data = cursor.fetchall()
        return jsonify(users_data)
    except Exception as e:
        app.logger.error(f"Error fetching all users: {e}")
        return jsonify({"error": "Kesalahan server saat memuat pengguna"}), 500
    finally:
        if conn.is_connected():
            cursor.close()
            conn.close()

@app.route('/uploaded/<filename>')
def uploaded_file(filename):
    """
    Melayani file statis dari direktori 'uploaded'.
    """
    UPLOAD_FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'uploaded')
    return send_from_directory(UPLOAD_FOLDER, filename)


@app.route('/info', methods=['GET'])
def model_info():
    return jsonify({
        'model': 'CNN maize leaf classifier',
        'version': '1.0',
        'input_size': target_size,
        'classes': classes
    })

if __name__ == '__main__':
    app.run(debug=True, host='0.0.0.0', port=5000)