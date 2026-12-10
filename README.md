# 🏎️ Sports Car Recommendation Engine

A full-stack sports car recommender. Pick a **target 0–60 MPH time** and a **maximum budget**, and the engine returns the closest-matching cars from a dynamic **SQLite / SQLAlchemy** inventory of 178 sports cars.

🔗 **Live demo:** [car-recommendation-engine-six.vercel.app](https://car-recommendation-engine-six.vercel.app/)

---

## 🖼️ Screenshots

Captured from the live deployment.

**Home screen** — default target of 3.5 s and a $100,000 budget.

![Home screen](screenshots/01-home.png)

**Loading state** — the button switches to `CALCULATING...` while the API request is in flight.

![Loading state](screenshots/02-loading.png)

**Budget cars** — target 4 s, budget $30,000. Only four cars in the dataset cost $30,000 or less, so four results are returned.

![Budget results](screenshots/03-budget-results.png)

**Mid-range** — target 5.8 s, budget $940,000. The top five matches, ranked best first.

![Mid-range results](screenshots/04-midrange-results.png)

**Hypercars** — target 7 s, budget $4,000,000 (the maximum the UI allows).

![Hypercar results](screenshots/05-luxury-results.png)

**Mixed range** — target 7 s, budget $400,000. A slow 0–60 target pulls in affordable sports cars alongside the luxury ones.

![Mixed-range results](screenshots/06-balanced-results.png)

---

## 🎯 Problem Statement

Choosing a sports car means balancing several dimensions at once: price, 0–60 MPH acceleration, horsepower and brand heritage. Most car sites rely on rigid manual filters. This project instead uses **similarity-based scoring** over database records, so a user can state a performance target and a budget and immediately see the closest real-world matches.

---

## 🚀 Key Features

- 🏎️ **Similarity-based matching** — scores every car in budget on how close its price and 0–60 time are to your targets (see [How It Works](#-how-it-works)).
- 🗄️ **Auto-seeded database** — on first launch the backend creates `car_inventory.db` and imports **178 unique cars** from the bundled CSV. If the database is ever unavailable, it falls back to reading the CSV directly.
- 📊 **Search logging** — every recommendation request is stored in `user_search_logs` (target time, budget, number of results).
- 🚘 **Garage / favorites API** — save and list favorite cars, with a custom note, through REST endpoints. *(Backend only for now — the web UI does not have a Garage view yet.)*
- 🔌 **REST API** — Express.js endpoints for recommendations and favorites.
- 🎨 **React + Vite frontend** — dark-themed UI with a loading state, error messages and an auto-fitting card grid.
- 🐳 **Docker-ready backend** — the included `Dockerfile` packages Node.js, Python and all dependencies.

---

## 🧠 How It Works

1. The user sets a **target 0–60 time** (1.8 – 7.0 s) and a **maximum budget** ($30,000 – $4,000,000).
2. The React app sends `POST /api/recommend` to the Express server.
3. Express launches `CR-Backend.py`, which queries the SQLite database through SQLAlchemy.
4. Cars priced **at or below the budget** are scored (if none qualify, the whole inventory is scored instead):

```text
score = 0.8 × |car_price − budget| / max_price_in_dataset
      + 0.2 × |car_0_60  − target| / max_0_60_in_dataset
```

5. Scores are sorted ascending (lower = closer match) and the **top 5** are returned, and the search is logged.

Price carries 80 % of the weight and acceleration 20 %, so results lean toward cars priced close to your budget — unless your 0–60 target is far from what those cars deliver.

### Architecture

```mermaid
flowchart LR
    A["React + Vite UI<br/>(Vercel)"] -->|"axios · POST /api/recommend"| B["Express API<br/>(Node.js, port 5001)"]
    B -->|"spawns"| C["CR-Backend.py<br/>(Python)"]
    C --> D[("SQLite<br/>car_inventory.db")]
    E["Sport car price.csv"] -.->|"seeded on first run"| D
```

---

## 🛠️ Tech Stack

**Frontend**
- React 19 + Vite
- Axios
- Plain CSS (dark theme)

**Backend**
- Node.js + Express 5 (API gateway; spawns the Python process per request)
- Python 3 with pandas (CSV import) and SQLAlchemy 2 (ORM)
- SQLite (`car_inventory.db`)

**Deployment**
- Frontend on Vercel
- Backend containerized with Docker

---

## 📁 Project Structure

```text
Car-Recommendation-engine/
├── backend/
│   ├── CR-Backend.py          # Scoring logic + CLI entry point called by server.js
│   ├── database.py            # SQLAlchemy models, CSV auto-seeder, queries
│   ├── server.js              # Express REST API (default port 5001)
│   ├── Sport car price.csv    # Raw dataset used to seed the database
│   ├── requirements.txt       # Python dependencies
│   ├── package.json           # Node dependencies (express, cors)
│   └── car_inventory.db       # Auto-generated on first run (git-ignored)
│
├── frontend/
│   ├── src/
│   │   ├── App.jsx            # Main UI: form, API call, result cards
│   │   ├── App.css
│   │   ├── index.css
│   │   └── main.jsx
│   ├── index.html
│   ├── vite.config.js
│   ├── vercel.json            # Vercel install command
│   ├── .env.development       # VITE_API_BASE_URL for local development
│   └── package.json
│
├── screenshots/               # README images
├── Dockerfile                 # Backend container image
├── .dockerignore
├── .gitignore
└── README.md
```

---

## 🗃️ Database Schema

The app uses an embedded SQLite database created automatically at `backend/car_inventory.db`.

| Table | Purpose | Columns |
|---|---|---|
| `cars` | Sports car inventory | `id`, `brand`, `model`, `year`, `engine_size`, `horsepower`, `torque`, `zero_to_sixty`, `price_usd`, `created_at` |
| `user_favorites` | Cars saved to the "Garage" | `id`, `car_id` → `cars.id`, `user_note`, `saved_at` |
| `user_search_logs` | History of searches | `id`, `target_time`, `target_budget`, `results_count`, `searched_at` |

### Dataset

`Sport car price.csv` contains 1,007 rows. Duplicate brand + model pairs are dropped on import, leaving **178 unique cars from 38 brands**, priced from **$25,000 to $5,200,000**, with 0–60 times from **1.85 s to 6.5 s**.

### Inspecting the stored data

After the backend has run once, run this from the repository root:

```bash
python -c "
import sqlite3, pandas as pd
conn = sqlite3.connect('backend/car_inventory.db')
print('=== TOTAL CARS IN DATABASE ===')
print(pd.read_sql_query('SELECT count(*) AS total_cars FROM cars;', conn))
print('\n=== SAMPLE CAR INVENTORY ===')
print(pd.read_sql_query('SELECT id, brand, model, horsepower, zero_to_sixty, price_usd FROM cars LIMIT 5;', conn))
print('\n=== SAVED GARAGE FAVORITES ===')
print(pd.read_sql_query('SELECT * FROM user_favorites;', conn))
print('\n=== RECENT SEARCHES ===')
print(pd.read_sql_query('SELECT * FROM user_search_logs ORDER BY id DESC LIMIT 5;', conn))
"
```

You can also open the file in [DB Browser for SQLite](https://sqlitebrowser.org/) or the VS Code *SQLite Viewer* extension.

---

## 📡 REST API

Base URL (local): `http://localhost:5001`

### `POST /api/recommend`

Returns up to 5 matching cars, best match first. Returns `[]` if nothing could be computed.

**Request**

```json
{
  "time": 4,
  "price": 30000
}
```

**Response** (shortened to the first two results)

```json
[
  {
    "id": 149,
    "Car_Name": "Chevrolet",
    "Car_Model": "Camaro",
    "Year": 2021,
    "Horsepower": 455,
    "Time": 4,
    "Price": 25000
  },
  {
    "id": 178,
    "Car_Name": "Ford",
    "Car_Model": "Mustang",
    "Year": 2021,
    "Horsepower": 310,
    "Time": 5.3,
    "Price": 27205
  }
]
```

### `GET /api/favorites`

Returns every car saved to the Garage, newest first.

```json
[
  {
    "favorite_id": 1,
    "car_id": 149,
    "brand": "Chevrolet",
    "model": "Camaro",
    "year": 2021,
    "zero_to_sixty": 4,
    "price_usd": 25000,
    "note": "Dream daily driver",
    "saved_at": "2026-12-09 17:21:12"
  }
]
```

### `POST /api/favorites`

Saves a car to the Garage. If `car_id` is omitted it defaults to `1`, and `note` defaults to `"My Favorite"`.

**Request**

```json
{
  "car_id": 149,
  "note": "Dream daily driver"
}
```

**Response**

```json
{ "status": "success" }
```

Use the `id` values returned by `/api/recommend` for `car_id`. If the database write fails, the response is `{ "status": "error" }`.

### Quick test

```bash
curl -X POST http://localhost:5001/api/recommend \
  -H "Content-Type: application/json" \
  -d '{"time": 4, "price": 30000}'
```

---

## ⚙️ Installation & Setup

### Prerequisites

- **Node.js 22** (the version used in the Dockerfile)
- **Python 3.10+**
- **Git**

### 1. Clone the repository

```bash
git clone https://github.com/saicharan-r02/Car-Recommendation-engine.git
cd Car-Recommendation-engine
```

### 2. Start the backend

```bash
cd backend
npm install
pip install -r requirements.txt
node server.js
```

The API starts on **http://localhost:5001** (override with the `PORT` environment variable). On the first run the database is created and seeded from the CSV automatically.

`server.js` launches Python as `python3` by default. If your Python command is different (typically `python` on Windows), set the `PYTHON` variable:

```powershell
# Windows PowerShell
$env:PYTHON = "python"; node server.js
```

```bash
# macOS / Linux
PYTHON=python3 node server.js
```

### 3. Start the frontend

Open a second terminal:

```bash
cd frontend
npm install
npm run dev
```

Vite serves the app at **http://localhost:5173**. In development the frontend reads the API address from `frontend/.env.development`:

```env
VITE_API_BASE_URL=http://localhost:5001
```

---

## 🐳 Docker (Backend)

Build and run the backend from the repository root:

```bash
docker build -t car-recommendation-backend .
docker run -p 5001:5001 car-recommendation-backend
```

The image installs Node.js dependencies and a Python virtual environment, copies `backend/`, and starts `node server.js` on port 5001.

> The SQLite file lives inside the container, so saved favorites and search logs are reset whenever the container is recreated.

---

## 🌐 Deployment

- **Frontend (Vercel):** import the repository, set the **Root Directory** to `frontend`, and add the environment variable `VITE_API_BASE_URL` pointing to your deployed backend URL (no trailing slash). `vercel.json` configures the install command.
- **Backend (Docker):** deploy the root `Dockerfile` to any container host. The server listens on the `PORT` environment variable and falls back to `5001`.

---

## 🔮 Possible Improvements

- Add a Garage page to the UI using the existing `/api/favorites` endpoints.
- Include horsepower and torque in the similarity score.
- Mount a persistent volume so the database survives container restarts.

---

## 👨‍💻 Author

Developed by **[Sai Charan](https://github.com/saicharan-r02)** — Automotive Machine Learning & Dynamic Recommendation Systems.
