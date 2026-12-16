import datetime
from flask import Flask, jsonify, request, g
import sqlite3

import numpy as np

from flask_jwt_extended import JWTManager, create_access_token, jwt_required
import torch
from werkzeug.security import check_password_hash

from database import init_db, close_connection, create_user, get_user_by_email
from utils import load_model, preprocess_image
from dotenv import load_dotenv
import os

# Load environment variables
load_dotenv()

app = Flask(__name__)
app.config['JWT_SECRET_KEY'] = os.getenv('JWT_SECRET_KEY')

jwt = JWTManager(app)
app.config['JWT_ACCESS_TOKEN_EXPIRES'] = datetime.timedelta(minutes=10)

@app.teardown_appcontext
def teardown_db(exception):
    """Close the database connection."""
    close_connection(exception)

@app.route('/signup', methods=['POST'])
def signup():
    data = request.json
    name = data.get('name')
    email = data.get('email')
    password = data.get('password')

    if not name or not email or not password:
        return jsonify({'error': 'Name, email, and password are required.'}), 400

    try:
        create_user(name, email, password)
        access_token = create_access_token(identity=email)
        return jsonify({'access_token': access_token}), 200
    except sqlite3.IntegrityError:
        return jsonify({'error': 'User already exists.'}), 400

@app.route('/login', methods=['POST'])
def login():
    data = request.json
    email = data.get('email')
    password = data.get('password')

    if not email or not password:
        return jsonify({'error': 'Email and password are required.'}), 400

    user = get_user_by_email(email)
    if not user or not check_password_hash(user[3], password):  # user[3] is the hashed password
        return jsonify({'error': 'Invalid email or password.'}), 401

    # Generate JWT token
    access_token = create_access_token(identity=email)
    return jsonify({'access_token': access_token}), 200



device = torch.device('cuda' if torch.cuda.is_available() else 'cpu')
MODEL_PATH = os.getenv('MODEL_PATH')
model = load_model(MODEL_PATH, device)

THRESHOLD = float(os.getenv('THRESHOLD'))

@app.route('/verify', methods=['POST'])
@jwt_required()
def verify_signature():
    if 'ref_signature' not in request.files or 'test_signature' not in request.files:
        return jsonify({"error": "both ref_signature and test_signature files are required"}), 400

    ref_file = request.files['ref_signature'].read()
    test_file = request.files['test_signature'].read()

    ref_img = preprocess_image(ref_file).to(device)
    test_img = preprocess_image(test_file).to(device)

    with torch.no_grad():
        emb_ref = model.forward_once(ref_img)
        emb_test = model.forward_once(test_img)
        dist = torch.nn.functional.pairwise_distance(emb_ref, emb_test, p=2).item()

    result = "genuine" if dist < THRESHOLD else "forged"

    return jsonify({
        "distance": dist,
        "result": result
    })

if __name__ == '__main__':
    with app.app_context():
        init_db()
    app.run(debug=True, port=5001,host='0.0.0.0')