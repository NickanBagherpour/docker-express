# **Docker Workshop — Real‑World Dev Flow**

## **Step 1 — Initial Project Setup: Node.js Express App**

> **Goal:** Create a minimal Express server running locally, ready to be containerized.

### **1. Create Project Folder & Install Dependencies**
```bash
mkdir docker-express
cd docker-express
npm init -y
npm install express
```

### **2. Create `index.js`**

**index.js**
```javascript
const express = require('express');
const app = express();

app.get('/', (req, res) => {
  res.send('<h1>Welcome to this server!</h1>');
});

const PORT = 4000;
app.listen(PORT, () => {
  console.log(`Server listening on port ${PORT}`);
});
```

### **3. Update `package.json` with Start Script**

**package.json**  
```json
{
  "name": "docker-express",
  "version": "1.0.0",
  "description": "",
  "main": "index.js",
  "scripts": {
    "start": "node index.js"
  },
  "keywords": [],
  "author": "",
  "license": "ISC",
  "dependencies": {
    "express": "^4.18.2"
  }
}
```

### **4. Create `.gitignore`**

**.gitignore**  
```gitignore
.DS_Store
.vscode
.idea
/node_modules/
/dist
/out
```

### **5. Test Locally**
```bash
node index.js
```
Visit [http://localhost:4000](http://localhost:4000) — you should see “Welcome to this server!”.

---

## **Step 2 — Draft & Test Dockerfile**

> **Goal:** Containerize our Express app using a minimal Node.js Alpine image.

### **1. Create `Dockerfile`**

**Dockerfile**  
```dockerfile
# Step 1: Base image
FROM node:20-alpine

# Step 2: Set working directory
WORKDIR /app

# Step 3: Copy package.json and install deps
COPY package*.json ./
RUN npm install

# Step 4: Copy source code
COPY . .

# Step 5: Expose port 4000
EXPOSE 4000

# Step 6: Start app
CMD ["npm", "start"]
```

### **2. Test Build & Run**

Here’s your table expanded with **more practical Docker container and image commands** so it becomes a handy cheat sheet for the workshop.  

---

| Command | Purpose |
|---------|---------|
| `docker build -t express-app-image .` | Build image from `Dockerfile` in current dir, tag as `express-app-image` |
| `docker images` / `docker image ls` | List all locally stored images |
| `docker run -d -p 4000:4000 --name express-app express-app-image` | Run container in detached mode, map host:container port `4000`, name container `express-app` |
| `docker ps` | List running containers |
| `docker ps -a` | List all containers (running **and** stopped) |
| `docker stop <container-id>` | Stop a running container |
| `docker start <container-id>` | Start a stopped container |
| `docker restart <container-id>` | Restart a running or stopped container |
| `docker rm <container-id>` | Remove a stopped container |
| `docker rm -fv <container-id>` | Remove container **and** its anonymous volumes |
| `docker logs <container-id>` | View container logs |
| `docker logs -f <container-id>` | Follow container log output in real time |
| `docker exec -it <container-id> sh` | Open interactive shell inside container (Alpine/BusyBox) |
| `docker exec -it <container-id> bash` | Open bash shell inside container (Debian/Ubuntu-based) |
| `docker image rm <image-id>` / `docker rmi <image-id>` | Remove image by ID (must stop & remove dependent containers first) |
| `docker build -f Dockerfile.dev -t express-app-dev .` | Build from a non‑default `Dockerfile` |
| `docker image prune` | Remove dangling/unreferenced images |
| `docker image inspect <image-id>` | Show image details (layers, ENV, etc.) |
| `docker container prune` | Remove all stopped containers |
| `docker stats` | Live CPU/memory/network usage of containers |
| `docker top <container-id>` | Show running processes inside a container |
| `docker commit <container-id> myimage:tag` | Create a new image from container state |
| `docker tag <image-id> repo/name:tag` | Re‑tag an image for pushing or versioning |
| `docker save -o file.tar myimage:tag` | Save image as `.tar` file (export) |
| `docker load -i file.tar` | Load image from `.tar` file (import) |
| `docker export <container-id> > container.tar` | Export container filesystem as `.tar` |
| `docker import container.tar myimage:tag` | Import container filesystem as image |


### **3. Verify Output**
Browser → [http://localhost:4000](http://localhost:4000) should show our **Welcome** page.

---

## **Step 3 — Use `.dockerignore` for Faster, Safer Builds**

> **Goal:** Prevent unnecessary or sensitive files from being sent to the Docker daemon during build, reducing build time and image size.

### **1. Why It’s Critical**
- **Performance:** Less data in build context → faster builds.  
- **Security:** Avoid sending secrets/Git history into images.  
- **Image Size:** Smaller build layers.  
- **CI/CD:** Stops large dirs from being uploaded to remote builders.

### **2. Create `.dockerignore`**

**.dockerignore**  
```dockerignore
# Dependencies
node_modules
npm-debug.log

# Git & metadata
.git
.gitignore
.dockerignore

# Build artifacts
dist
out
.DS_Store

# Docker build files themselves
Dockerfile
```

### **3. Proof It Works — Build Context Size Difference**
**Without `.dockerignore`:**
```bash
docker build -t no-ignore-image .
# Output: Sending build context to Docker daemon  125 MB
```

**With `.dockerignore`:**
```bash
docker build -t ignore-image .
# Output: Sending build context to Docker daemon  8 MB
```
✅ Huge drop in context size.

### **4. Runtime Verification**
```bash
docker run -d -p 4000:4000 --name ignore-test ignore-image
docker exec -it ignore-test sh
ls -la
cat index.js
```
- Confirm excluded folders/files aren’t present inside `/app` in the container.

---

## **Step 4 — App Images: The “Nothing Changes” Issue**

> **Goal:** Show image immutability — why local edits are ignored unless the image is rebuilt.

### **1. Break Scenario**

**Start fresh from working container:**
```bash
docker run -d -p 4000:4000 --name express-app express-app-image
```
Browser output:
```
Welcome to this server!
```

**Local edit to `index.js`:**  

**index.js**  
```javascript
const express = require("express");
const app = express();

app.get("/", (req, res) => {
  res.send("<h1>Hello from local code change!</h1>");
});

app.listen(4000, () => {
  console.log("Server running on port 4000");
});
```

**Refresh browser:**  
❌ *No change* — still “Welcome to this server!”

### **2. Why?**

Docker copies all app files into the image **at build time**.  
The container runs that copy. Your edits live on the host, not in the running container’s filesystem, unless you use a **bind mount**.

### **3. Proof Steps**

**A. Restart container:**  
```bash
docker restart express-app
```
❌ Still old text.

**B. Remove and re‑run:**
```bash
docker rm -f express-app
docker run -d -p 4000:4000 --name express-app express-app-image
```
❌ Still old text.

**C. Inspect container’s `index.js`:**
```bash
docker exec -it express-app sh
cat index.js
```
Shows old “Welcome to this server!”  
The new “Hello from local code change!” never entered the container.

### **4. Fix — Rebuild Image**  

**Rebuild after changes:**
```bash
docker build -t express-app-image .
```

**Run new container:**
```bash
docker run -d -p 4000:4000 --name express-app express-app-image
```

**Refresh browser:**  
✅ Shows “Hello from local code change!”

**Inspect container’s `index.js`:**
```bash
docker exec -it express-app sh
cat index.js
```
✅ Matches updated file content above.

---

## **Step 5 — Immutable Image Problem & Bind‑Mount Fix**

### **Part 1 — Break Scenario: Immutable Images**
**Start fresh from working container:**
```bash
docker run -d -p 4000:4000 --name express-app express-app-image
```
Browser output:
```
Welcome to this server!
```

**Edit `index.js` locally:**

**index.js**  
```javascript
const express = require("express");
const app = express();

app.get("/", (req, res) => {
  res.send("<h1>Hello from local code change!</h1>");
});

app.listen(4000, () => {
  console.log("Server running on port 4000");
});
```

**Refresh browser:**  
❌ Still shows “Welcome to this server!”

**Why?**  
Docker copies app files into the image at build time. The container runs **its own copy**, unaffected by host edits — unless you mount the source folder into the container.

**Proof Steps:**
```bash
docker restart express-app          # Still old text
docker rm -f express-app
docker run -d -p 4000:4000 --name express-app express-app-image
docker exec -it express-app sh
cat index.js                        # Old file content
```

### **Part 2 — Fix: Bind‑Mount for Live Code Sync**

With a **bind mount**, your local folder replaces `/app` inside the container, so edits are instantly reflected.

**Run Container with Bind‑Mount**

**Mac / Linux**
```bash
docker run -d -p 4000:4000 -v $(pwd):/app --name express-live express-app-image
```

**Windows PowerShell**
```powershell
docker run -d -p 4000:4000 -v ${PWD}:/app --name express-live express-app-image
```

**Windows CMD**
```cmd
docker run -d -p 4000:4000 -v %cd%:/app --name express-live express-app-image
```

**Test Live Sync**

Update `index.js` locally:

**index.js**  
```javascript
const express = require("express");
const app = express();

app.get("/", (req, res) => {
  res.send("<h1>Hot reload working!</h1>");
});

app.listen(4000, () => {
  console.log("Server running on port 4000");
});
```

1. Save file locally.  
2. Refresh browser → ✅ Shows “Hot reload working!” immediately.  
3. No rebuild needed — container reads directly from local disk.

**Inspect from container:**
```bash
docker exec -it express-live sh
cat index.js                        # Should match the latest local change
```

**Why This Rocks for Dev:**
- **Instant feedback:** See changes without `docker build`.
- **Rapid prototyping:** Ideal for front‑end/back‑end feature iteration.
- **Consistent environment:** Your local code runs in containerized Node.

---

## **Step 6 — Node Still Doesn’t Auto‑Reload in a Container**

### **Scenario Walkthrough**
1. **Container running with bind‑mount**:
   ```bash
   docker run -d -p 4000:4000 -v $(pwd):/app --name express-app express-app-image
   ```
   This means any local change to files in the current directory is mirrored into `/app` inside the container.

2. **Make a change to `index.js` locally**:
   ```javascript
   app.get('/', (req, res) => {
     res.send('<h1>Welcome to this NEW server!</h1>');
   });
   ```

3. **Refresh browser** → **Nothing changes**  
   Still shows old content.

4. **Check inside container**:
   ```bash
   docker exec -it express-app sh
   cat index.js
   ```
   → You see the updated code inside the container.

5. **Restart container**:
   ```bash
   docker restart express-app
   ```
   → Refresh browser again → **Now you see the new content**.


### **Reason**
- By default, `node index.js` runs **once** and keeps serving from that process.  
- Node does **not** watch for file changes.  
- Even though files inside `/app` change due to the bind‑mount, the running Node process doesn’t reload — it must be restarted to pick up changes.


### **Real‑World Fixes**

**Use `nodemon` for development**:
   - Install:
     ```bash
     npm install --save-dev nodemon
     ```
  - Update `package.json`:**
    ```json
    "scripts": {
      "start": "node index.js",
      "dev": "nodemon -L index.js"
    }
    ```
   - Update Dockerfile `CMD` for dev:

```dockerfile
    FROM node:20-alpine
    
    WORKDIR /app
    
    COPY package*.json ./
    RUN npm install
    
    COPY . .
    
    EXPOSE 4000
    
    CMD ["npm", "run", "dev"]
```

---

## **Step 7 — Bind‑Mount Pitfall & Read‑Only Protection**

### **Part 1 — Normal Bind‑Mount (unsafe for host files)**

Run container with a standard read/write bind‑mount to `/app`:
```bash
docker run -d -p 4000:4000 -v $(pwd):/app --name express-app express-app-image
```

**Test: Container can delete host files**

Enter the container:
```bash
docker exec -it express-app sh
rm -rf node_modules
exit
```

Check your host:
```bash
ls node_modules
```
❌ **Gone!**  
Because the bind‑mount is bidirectional, any deletion inside the container instantly deletes the same files on the host.

---

### **Part 2 — Read‑Only Bind‑Mount (safe for host files)**

Run container with a read‑only bind‑mount to `/app`:
```bash
docker run -d -p 4000:4000 -v $(pwd):/app:ro --name express-app express-app-image
```

**Test: Container cannot delete host files**

Enter the container:
```bash
docker exec -it express-app sh
rm -rf node_modules
```
Result:
```
rm: cannot remove 'node_modules': Read-only file system
```
✅ **Protected!**  
The container cannot alter or delete anything in `/app` — local files on your host remain safe no matter what happens inside the container.

---

**Key Takeaway:**  
- **Normal bind‑mount (`/app`)** → Host and container share writable access → unsafe if container scripts run `rm` or modify files.  
- **Read‑only bind‑mount (`/app:ro`)** → Host files are fully protected → safest when you don’t want the container to modify your workspace.  

Example minimal server in `index.js` still works for reading files:
```javascript
const express = require("express");
const app = express();

app.get("/", (req, res) => {
  res.send("<h1>Hot reload working!</h1>");
});

app.listen(4000, () => {
  console.log("Server running on port 4000");
});
```

This makes it crystal‑clear in the workshop that switching to `:ro` not only prevents accidental edits, but **physically blocks deletions from the container side**.  

---

## **Step 8 — Using Environment Variables in Docker**

> **Goal:** Configure container behaviour (port, runtime mode, secrets) without modifying code or rebuilding images.

### **1 — Refactor Express App to Use `PORT` Env Variable**

**index.js**  
```javascript
const express = require('express');
const app = express();

app.get('/', (req, res) => {
  res.send(`<h1>Welcome to this server!</h1>`);
});

// Read PORT from environment, default to 4000
const PORT = process.env.PORT || 4000;

app.listen(PORT, () => {
  console.log(`Server listening on port ${PORT}`);
});
```

### **2 — Update `Dockerfile` to Supply Default PORT**

**Dockerfile**  
```dockerfile
FROM node:20-alpine
WORKDIR /app

COPY package*.json ./
RUN npm install
COPY . .

# Default env var for container
ENV PORT=4000

# Expose using the variable
EXPOSE $PORT

# Use dev script to allow hot reload if desired
CMD ["npm", "run", "dev"]
```

### **3 — Test Default Config**

```bash
docker build -t express-app-image .
docker run -d -p 4000:4000 --name express-app express-app-image
# Browser -> http://localhost:4000
```
✅ Works with default PORT value defined in `Dockerfile`.

### **4 — Override Env Variable Inline**

```bash
docker run -d -p 5000:5000 -v $(pwd):/app:ro -v /app/node_modules --name express-app -e PORT=5000 express-app-image
# Browser -> http://localhost:5000
```
More env vars:

```bash
docker run -d -p 5000:5000 -v $(pwd):/app:ro -v /app/node_modules --name express-app -e PORT=5000 -e MODE=production express-app-image
```

✅ Now app listens inside container on port 5000.


### **5 — Use `.env` File for Config**

**.env**  
```
PORT=5000
MODE=production
```

Run container using `.env` file:  
```bash
docker run -d --env-file ./.env -p 5000:5000 -v $(pwd):/app:ro -v /app/node_modules --name express-app express-app-image
```

✅ Secrets/configs kept out of image and Git history.


### **6 — Inspect Inside Container**
```bash
docker exec -it express-app sh
printenv | grep PORT
```
Output:
```
PORT=5000
```

### **7 — Port Mapping vs `PORT` Env**
- `-e PORT=5000` → App listens in container on port `5000`
- `-p <HOST>:<CONTAINER>` → Maps host port to container’s internal listening port

**Example remap:**
```bash
docker run -d -p 8080:3000 -e PORT=3000 express-app-image
```
Host: `8080` → Container: `3000`

Mismatch between `PORT` env and exposed mapping will break accessibility.

---

## **Step 9 — `ARG` vs `ENV` in Docker**


### **Why This Matters**
Docker supports two main ways to pass variables into builds and containers:

| **ARG** | **ENV** |
|---------|---------|
| Accessible **only during build** stages | Accessible during **runtime** inside the container |
| Not persisted in the final image’s environment | Persisted in the image, available to running processes |
| Set with `--build-arg` during `docker build` | Overridable with `-e` on `docker run` or via Compose |
| Often used for version pinning or build‑secrets | Used for configuration, ports, modes, etc. |


### **1 — Example `Dockerfile` with ARG and ENV**

**Dockerfile**  
```dockerfile
# Accept Node.js version at build-time only
ARG VERSION_NODE=20
FROM node:${VERSION_NODE}-alpine

WORKDIR /app

COPY package*.json ./
RUN npm install
COPY . .

# Runtime configuration
ENV PORT=3000

# Expose using ENV variable
EXPOSE $PORT

CMD ["npm", "start"]
```

### **2 — Test `ARG` Usage (Build‑time variable)**
```bash
docker build --build-arg VERSION_NODE=22 -t express-app-image .
```
- The `FROM node:${VERSION_NODE}-alpine` line will use Node.js version **22**.
- Inside container:  
  ```bash
  docker run --rm express-app-image node -v
  ```
  Output:
  ```
  v22.x.x
  ```
- The `VERSION_NODE` ARG is **not available** at runtime:
  ```bash
  docker run --rm express-app-image printenv | grep VERSION_NODE
  ```
  Output: *(empty)*


### **3 — Test `ENV` Usage (Runtime variable)**
```bash
docker run -d -p 3000:3000 --name express-app express-app-image
docker exec -it express-app printenv | grep PORT
```
Output:
```
PORT=3000
```
✅ `PORT` is persisted and available in runtime.


### **4 — Override `ENV` at Runtime**
```bash
docker run -d -p 5000:5000 -e PORT=5000 --name express-app express-app-image
docker exec -it express-app printenv | grep PORT
```
Output:
```
PORT=5000
```
✅ Runtime config changed without rebuilding image.


💾 **Commit changes:**
```bash
git add Dockerfile
git commit -m "build: demonstrate ARG vs ENV usage with Dockerfile example"
```

---

## **Step 10 — Volume Management & Cleanup**

### **Why This Matters**
We often map `/app/node_modules` to a named volume in dev to protect dependencies during bind‑mounts.  
Over time, old or unused volumes can consume large amounts of space — especially after multiple project iterations.

### **1 — List Existing Volumes**
```bash
docker volume ls
```

**Example output:**
```
DRIVER    VOLUME NAME
local     express-app_node_modules
local     mydb_data
local     some_other_volume
```

---

### **2 — Remove a Specific Volume**
```bash
docker volume rm express-app_node_modules
```
⚠️ You must **stop/remove** any container using the volume first, or Docker will throw an error.


### **3 — Prune All Unused Volumes**
```bash
docker volume prune
```
- Deletes **all volumes** not currently attached to a running container.
- Ideal after wiping outdated dev setups.
- ⚠️ This is irreversible — make sure you don’t need the data.


### **4 — Remove Container + Its Anonymous Volume(s)**
```bash
docker rm -fv express-app
```
- `-f` → force remove the container (stop if running).  
- `-v` → also delete any **anonymous volumes** attached when it was created.

---

### **Step 11 — Introduce docker-compose**

Instead of long `docker run` commands, define config in YAML and run everything with one command.

**docker-compose.yml**
```yaml
version: "3"

services:
  express-app:
    build: .
    image: express-app-image:latest
    container_name: "express-app"
    ports:
      - "4000:4000"
    volumes:
      - ./:/app:ro
      - /app/node_modules
    environment:
      - PORT=4000
```

**Commands:**
```bash
docker compose up -d
docker compose down -v
docker compose up -d --build
```

- `down -v` removes containers + networks + volumes
- `--build` forces image rebuild

💾 Commit:
```bash
git add docker-compose.yml
git commit -m "build: add base docker-compose.yml for express-app"
```

---

## **Step 12 — Multi‑file Compose Setup (dev/prod)**

### **Why This Matters**
We want a single base `docker-compose.yml` for shared configuration (ports, environment), then separate override files for **development** and **production**.  
Multi‑file setups let us mix base + overrides without duplicating content.


### **1 — Base Compose File**

**docker-compose.yml**  
```yaml
version: "3"
services:
  express-app:
    build: .
    ports:
      - "4000:4000"
    environment:
      - PORT=4000
```

### **2 — Dev Override File**

**docker-compose.dev.yml**  
```yaml
version: "3"
services:
  express-app:
    container_name: "express-app-dev"
    volumes:
      - ./:/app:ro
      - /app/node_modules
```

### **3 — Prod Override File**

**docker-compose.prod.yml**  
```yaml
version: "3"
services:
  express-app:
    container_name: "express-app-prod"
    command: npm run start
```

💾 **Commit changes**  
```bash
git add docker-compose.dev.yml docker-compose.prod.yml docker-compose.yml
git commit -m "build: add multi-file compose for dev/prod environments"
```

---

## **Step 13 — Running with Multiple Compose Files**

### **1 — Development Setup**
```bash
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d
```
- Spins up `express-app-dev`
- Mounts host code (`:ro` for safety) with a separate `/app/node_modules` volume  
- Runs `npm run dev`

### **2 — Production Setup**
```bash
docker compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```
- Spins up `express-app-prod`
- Runs `node ./index.js` (no hot reload, minimal dependencies for prod)


### **3 — How Compose Merges**
- Compose merges YAML top to bottom.
- Later files **override** earlier ones for identical service names.
- This is why the base `docker-compose.yml` holds common config while overrides replace or append.


### **4 — Auto‑loaded Overrides**
If you name your dev override `docker-compose.override.yml`, Compose will load it automatically when simply running:
```bash
docker-compose up -d
```
This is handy for local development defaults.

These two steps now give a robust base for switching between dev and prod simply by choosing which Compose files to combine — fast, consistent, and environment-specific.

---
