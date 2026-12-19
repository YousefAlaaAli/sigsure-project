# SigSure — Offline Signature Verification

![Python](https://img.shields.io/badge/Python-3.10+-3776AB?logo=python&logoColor=white)
![PyTorch](https://img.shields.io/badge/PyTorch-Triplet%20Network-EE4C2C?logo=pytorch&logoColor=white)
![Flask](https://img.shields.io/badge/Flask-REST%20API-000000?logo=flask&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Mobile%20App-02569B?logo=flutter&logoColor=white)

**SigSure** is a mobile-first system that tells whether a handwritten signature is **genuine** or **forged**. The user signs in, uploads a *reference* signature and a *test* signature from the app, and the backend compares them with a deep-learning model and returns the verdict in a few seconds.

> Final Year Project (TM471-B) — Faculty of Computer Studies, Arab Open University, Egypt.
> Author: **Yousef Alaa Ali Hassan** · Supervisor: **Dr. Mahmoud Atallah** · May 2025

---

## Table of Contents

- [How it works](#how-it-works)
- [Features](#features)
- [Tech stack](#tech-stack)
- [Repository structure](#repository-structure)
- [Getting started](#getting-started)
- [API reference](#api-reference)
- [The model](#the-model)
- [Training](#training)
- [Testing](#testing)
- [Security notes](#security-notes)
- [Limitations and future work](#limitations-and-future-work)

---

## How it works

Instead of classifying a signature directly, SigSure uses **metric learning**. A convolutional network maps each signature image to a 10-dimensional embedding so that genuine signatures of the same person land close together and forgeries land far away. At verification time the two uploaded images are embedded and the **Euclidean distance** between them is compared with a fixed threshold:

```
distance < THRESHOLD  →  genuine
distance ≥ THRESHOLD  →  forged
```

```mermaid
flowchart LR
    A[Flutter app] -- "login / signup" --> B[Flask API]
    A -- "2 signature images + JWT" --> B
    B --> C[Preprocessing<br/>grayscale · resize · normalize]
    C --> D[Triplet Network<br/>10-D embeddings]
    D --> E[Euclidean distance<br/>vs. threshold]
    E -- "genuine / forged" --> A
    B <--> F[(SQLite<br/>users.db)]
```

## Features

- Email/password **sign-up and login** with hashed passwords and **JWT** authentication.
- Upload two signature images (gallery or camera) and get a **genuine / forged** result with the measured distance.
- Protected `/verify` endpoint — requests without a valid token are rejected with `401`.
- Lightweight local deployment: SQLite database, no external services required.
- Cross-platform Flutter client (Android, iOS, Web, Windows, Linux, macOS targets are generated).

## Tech stack

| Layer | Technology |
| --- | --- |
| Mobile / client | Flutter (Dart) |
| API | Python, Flask, Flask-JWT-Extended |
| Model | PyTorch (custom CNN trained with triplet loss) |
| Image processing | Pillow, torchvision transforms |
| Database | SQLite (`sqlite3`), passwords hashed with Werkzeug |
| Model training | Kaggle notebook (GPU) |

## Repository structure

```
.
├── backend/                 # Flask API + model inference
│   ├── main.py              # Routes: /signup, /login, /verify
│   ├── model.py             # TripletNetwork and TripletLoss
│   ├── database.py          # SQLite helpers (users table)
│   ├── utils.py             # Model loading and image preprocessing
│   ├── test_api.py          # API test script
│   ├── model_weights.pt     # Trained weights (~7.9 MB)
│   ├── images/              # Sample signature images for testing
│   ├── requirements.txt
│   └── .env.example         # Template for required environment variables
├── sigsure/                 # Flutter application
│   ├── lib/                 # Login, sign-up and upload screens, auth service
│   └── pubspec.yaml
└── README.md
```

## Getting started

### Prerequisites

- Python 3.10 or newer
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- An Android emulator or a physical device (for the mobile app)

### 1. Run the backend

```bash
cd backend

# (recommended) create a virtual environment
python -m venv venv
venv\Scripts\activate          # Windows
# source venv/bin/activate     # macOS / Linux

pip install -r requirements.txt
```

Create your environment file from the template and fill in the values:

```bash
copy .env.example .env         # Windows
# cp .env.example .env         # macOS / Linux
```

| Variable | Description |
| --- | --- |
| `JWT_SECRET_KEY` | Long random string used to sign JWT tokens. Keep it private. |
| `MODEL_PATH` | Path to the trained weights, e.g. `model_weights.pt` (relative to `backend/`). |
| `THRESHOLD` | Distance threshold that separates genuine from forged. |

Start the server:

```bash
python main.py
```

The API listens on `http://0.0.0.0:5001`. The SQLite database (`users.db`) is created automatically on first start.

### 2. Run the mobile app

```bash
cd sigsure
flutter pub get
flutter run
```

Point the app at your backend address. When using the **Android emulator**, the host machine is reachable at `http://10.0.2.2:5001` (this is the setup used during testing). On a physical device, use your computer's local network IP instead.

## API reference

Base URL: `http://localhost:5001`

### `POST /signup`

Create a new account.

```json
{ "name": "Jane Doe", "email": "jane@example.com", "password": "secret123" }
```

| Status | Meaning |
| --- | --- |
| `200` | Account created, returns `{ "access_token": "..." }` |
| `400` | Missing fields, or the email is already registered |

### `POST /login`

```json
{ "email": "jane@example.com", "password": "secret123" }
```

| Status | Meaning |
| --- | --- |
| `200` | Returns `{ "access_token": "..." }` |
| `400` | Email or password missing |
| `401` | Invalid email or password |

### `POST /verify` 🔒

Requires the header `Authorization: Bearer <access_token>` and a `multipart/form-data` body with two image files:

| Field | Description |
| --- | --- |
| `ref_signature` | The reference (known genuine) signature |
| `test_signature` | The signature to be checked |

```bash
curl -X POST http://localhost:5001/verify \
  -H "Authorization: Bearer <access_token>" \
  -F "ref_signature=@reference.png" \
  -F "test_signature=@test.png"
```

Example response:

```json
{ "distance": 0.42, "result": "genuine" }
```

| Status | Meaning |
| --- | --- |
| `200` | Returns the Euclidean `distance` and `result` (`genuine` or `forged`) |
| `400` | One or both image files are missing |
| `401` | Missing or invalid JWT |

> Access tokens expire after **10 minutes**; log in again to get a new one.

## The model

The verifier is a **Triplet Network**: one CNN with shared weights is applied to an *anchor*, a *positive* (same person, genuine) and a *negative* (forged) signature during training. Only a single branch (`forward_once`) is needed at inference time.

- **Input:** grayscale image resized to **270 × 650**, normalized with mean 0.5 / std 0.5.
- **Feature extractor:** 4 convolution blocks (1 → 20 → 40 → 80 → 160 channels, kernels 9 / 7 / 5 / 3), each with ReLU, Local Response Normalization, max-pooling and Dropout2d, followed by adaptive average pooling to 4 × 4.
- **Embedding head:** fully connected layers 2560 → 640 → 160 → 40 → **10**.
- **Loss:** triplet loss with margin 1.0 — `max(0, d(anchor, positive) − d(anchor, negative) + margin)`.

## Training

The model was trained in a Kaggle notebook on a GPU.

| Item | Value |
| --- | --- |
| Datasets | *Sign_data* (genuine/forged signatures per writer) and *UTSig* from Kaggle |
| Triplets | Anchor/positive = two different genuine signatures of one writer; negative = a forged signature of the same writer |
| Split | 80 % training / 20 % validation |
| Optimizer | Adam, learning rate 5e-4, weight decay 5e-4 |
| Batch size | 16 |
| Schedule | Up to 18 epochs with early stopping (patience 5) |

Results reported in the project report: about 10.6 k training triplets, validation loss as low as 0.0004, and an average verification time of **3–4 seconds** per request on the development machine.

The datasets are **not** included in this repository; download them from Kaggle if you want to retrain.

## Testing

The project was tested at several levels: unit tests for the database helpers, integration tests for the `/verify` endpoint, and system tests with the Flutter app on an Android emulator, plus usability, performance and security checks.

### Testing the API with Postman

With the server running (`python main.py`), you can try every endpoint in [Postman](https://www.postman.com/):

1. **Sign up / log in**
   - Create a `POST` request to `http://localhost:5001/signup` (or `/login`).
   - In **Body → raw → JSON**, send the fields shown in the [API reference](#api-reference).
   - Copy the `access_token` from the response.
2. **Verify a signature**
   - Create a `POST` request to `http://localhost:5001/verify`.
   - In the **Authorization** tab, choose **Bearer Token** and paste the `access_token`.
   - In **Body → form-data**, add two keys named `ref_signature` and `test_signature`, set each key's type to **File**, and pick the two images (the `backend/images/` folder contains samples).
   - Send the request; the response contains the `distance` and the `result`.
3. **Negative cases worth checking**
   - Calling `/verify` without a token or with an expired one returns `401`.
   - Sending only one image returns `400`.
   - Logging in with a wrong password returns `401`.

To run the API test script against a running server instead:

```bash
cd backend
python test_api.py
```

## Security notes

- Passwords are never stored in plain text; they are hashed with Werkzeug before being saved.
- The `/verify` endpoint is protected by JWT.
- Secrets live in `backend/.env`, which is excluded from version control. **Never commit your real `.env` file or `users.db`.**
- `main.py` starts Flask with `debug=True` and listens on all network interfaces — fine for development, but use a production WSGI server and disable debug mode before any real deployment.

## Limitations and future work

- The threshold is fixed and was calibrated on a moderate-size dataset, so accuracy may vary for other languages or signature styles.
- Not implemented yet because of time constraints: **verification history log** and **"forgot password"** recovery.
- Ideas for the next version: a larger and more diverse dataset, multi-signature verification, per-user enrolled reference signatures, cloud-hosted database, and integration with real-world systems such as attendance or banking authentication.

## Acknowledgements

Supervised by **Dr. Mahmoud Atallah**, Arab Open University – Egypt. Datasets: *UTSig* and *Sign_data* (Kaggle).
