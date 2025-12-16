# q3minetest – Entwicklungs- & Server-Workflow

Dieses Repository enthält **Code, Konfiguration und Mods** für unsere  
Minetest/Luanti-Server, **nicht jedoch die laufenden Welten selbst**.

Ziel dieses Setups:

- lokal auf dem Mac entwickeln und testen  
- Änderungen per Git versionieren  
- auf dem Server per `git pull` deployen  
- Welten separat und kontrolliert synchronisieren  

---

## Grundprinzip

### Git ist zuständig für

- Docker / `docker-compose.yml`
- Startskripte (z. B. `luanti-start.sh`)
- `minetest.conf`
- Mods / Games
- Welt-**Metadaten** (Seed- & Eingabedaten)

### Git ist **nicht** zuständig für

- laufende Welt-Datenbanken
- Spieler-, Auth- und Mod-Speicher
- Logs, Caches, temporäre Dateien

**Welten werden per `rsync` verwaltet, nicht per Git.**

---

## Welt-Dateien: Was gehört wohin?

### ❌ NICHT im Git (laufzeitgeneriert)

Diese Dateien werden **niemals committet**:

- `world/map.sqlite`
- `world/players.sqlite`
- `world/auth.sqlite`
- `world/mod_storage.sqlite`

Diese Dateien ändern sich permanent und sind nicht merge-fähig.

---

### ✅ IM Git (Welt-Metadaten & Eingaben)

Diese Dateien dürfen und sollen versioniert werden:

- `world/world.mt`
- `world/*.json` (z. B. OSM-Daten)
- `world/*.osm`
- `world/*.txt`
- sonstige feste Konfig- oder Seed-Dateien

---

## Typischer Workflow (empfohlen)

### 1) Welt vom Server lokal holen (DEV)

```bash
rsync -avz \
  user@server:/pfad/zur/world/ \
  servers/30001/world/
```

- Welt vom Produktivserver lokal verfügbar machen  
- lokal testen und experimentieren  
- Welt darf lokal verändert oder zerstört werden  
- **keine Welt-Datenbanken committen**

---

### 2) Code ändern & versionieren

```bash
git status
git commit -am "Mod XYZ angepasst"
git push
```

- es werden **nur Code, Konfiguration und Mods** versioniert  
- keine Welt-Daten, keine Spieler-Daten  

---

### 3) Deployment auf dem Server

```bash
git pull
docker compose up -d
```

- Server zieht nur Code-Änderungen  
- bestehende Welt bleibt unverändert  
- keine Datenverluste durch Git  

---

### 4) Änderungen an Welten bewusst durchführen

Wenn Änderungen an der Weltstruktur nötig sind (z. B. neue Seed-Daten,  
OSM-Importe, vorbereitete Tutorial-Welten):

- Änderungen **lokal** durchführen  
- relevante Welt-Metadaten (z. B. `*.json`, `*.osm`) ins Git aufnehmen  
- eigentliche Welt-Daten weiterhin per `rsync` verwalten  

---

## Empfohlene Struktur für Experimente

Für Mod-Tests oder Experimente **nicht die Produktivwelt nutzen**.

Beispiel:

```
servers/
  30001/        # Produktiv
  30001-dev/    # Entwicklung / Tests
```

Eigenschaften:

- gleicher Code & gleiche Mods  
- eigene `world/`  
- eigener Port (z. B. 30011)  

---

## Sonderfall: Welten im Git

Welten werden **nur in Ausnahmefällen** versioniert, z. B.:

- Tutorial- oder Demo-Welten  
- Read-only-Welten  
- keine Spieler  
- reproduzierbare Beispiele  

Diese Fälle müssen **explizit dokumentiert** werden.

---

## Merksatz

> **Git versioniert Code.**  
> **rsync bewegt Welten.**  
> **Produktivdaten werden niemals gemergt.**
