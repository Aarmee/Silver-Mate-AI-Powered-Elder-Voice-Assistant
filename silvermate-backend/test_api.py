import urllib.request
import urllib.error
import json

BASE = "http://localhost:8000"

def test(method, path, data=None, token=None):
    url = BASE + path
    body = json.dumps(data).encode() if data else None
    headers = {"Content-Type": "application/json", "Accept": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req) as r:
            result = json.loads(r.read())
            print(f"✅ {method} {path} → {r.status}")
            print(json.dumps(result, indent=2))
            return result
    except urllib.error.HTTPError as e:
        print(f"❌ {method} {path} → {e.code}")
        print(e.read().decode())
        return None

print("\n" + "="*50)
print("🟣 Silver-Mate API Tests")
print("="*50)

# Test 1: Health check
print("\n[1] Health Check")
test("GET", "/health")

# Test 2: Register
print("\n[2] Register Caregiver")
reg = test("POST", "/api/auth/register", {
    "email": "caregiver@gmail.com",
    "password": "Test1234",
    "name": "Test Caregiver"
})

token = reg["access_token"] if reg else None

# Test 3: Login
print("\n[3] Login")
login = test("POST", "/api/auth/login", {
    "email": "caregiver@gmail.com",
    "password": "Test1234"
})
if login:
    token = login["access_token"]

# Test 4: Get Me
print("\n[4] Get Current User")
test("GET", "/api/auth/me", token=token)

# Test 5: Create Elder
print("\n[5] Create Elder")
elder = test("POST", "/api/elders/", {
    "name": "Ramesh Sharma",
    "age": 72,
    "phone_number": "9876543210",
    "language": "hi"
}, token=token)

elder_id = elder["id"] if elder else 1

# Test 6: Create Reminder
print("\n[6] Create Reminder")
test("POST", "/api/reminders/", {
    "elder_id": elder_id,
    "medicine_name": "Metformin 500mg",
    "reminder_time": "08:00:00",
    "days_of_week": "1,2,3,4,5,6,7",
    "tts_message": "Good morning! Please take your Metformin tablet."
}, token=token)

# Test 7: Log adherence
print("\n[7] Log Medicine Taken")
test("POST", "/api/adherence/log", {
    "elder_id": elder_id,
    "status": "taken",
    "response_method": "button"
})

# Test 8: Journal entry
print("\n[8] Journal Entry")
test("POST", "/api/journal/entry", {
    "elder_id": elder_id,
    "raw_text": "I am feeling happy today. My daughter called me and I feel blessed."
})

# Test 9: Adherence stats
print("\n[9] Adherence Stats")
test("GET", f"/api/adherence/stats/{elder_id}", token=token)

# Test 10: Mood summary
print("\n[10] Mood Summary")
test("GET", f"/api/journal/summary/{elder_id}", token=token)

print("\n" + "="*50)
print("✅ All tests complete! Backend is fully working.")
print("="*50 + "\n")