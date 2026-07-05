import { STATUS, makeItem } from "./item";

const DB_NAME = "peregrino-playback";
const DB_VERSION = 1;
const STORE = "items";

function promisifyRequest(request) {
  return new Promise((resolve, reject) => {
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}

function promisifyTransaction(tx) {
  return new Promise((resolve, reject) => {
    tx.oncomplete = () => resolve();
    tx.onerror = () => reject(tx.error);
    tx.onabort = () => reject(tx.error);
  });
}

// Raw IndexedDB — the schema here is simple CRUD plus one ordered read, so a
// hand-rolled wrapper is enough; no `idb`-style dependency needed. Every
// method here is part of the PlaybackStore contract (see ./contract.js) and
// deals only in plain objects/ids — IndexedDB specifics (cursors, key
// ranges, transactions) never leak past this file.
export class IndexedDBPlaybackStore {
  #dbPromise;

  constructor() {
    this.#dbPromise = this.#open();
  }

  #open() {
    return new Promise((resolve, reject) => {
      const request = indexedDB.open(DB_NAME, DB_VERSION);
      request.onupgradeneeded = () => {
        const db = request.result;
        const store = db.createObjectStore(STORE, { keyPath: "id" });
        store.createIndex("by_status_position", ["status", "position"]);
      };
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
  }

  async enqueueNext(candidate, opts = {}) {
    return this.#enqueue(candidate, opts, "next");
  }

  async enqueueEnd(candidate, opts = {}) {
    return this.#enqueue(candidate, opts, "end");
  }

  async listPending() {
    return this.#listByStatus(STATUS.PENDING);
  }

  async listHistory() {
    const [played, skipped] = await Promise.all([
      this.#listByStatus(STATUS.PLAYED),
      this.#listByStatus(STATUS.SKIPPED),
    ]);
    return [...played, ...skipped].sort(
      (a, b) => (b.playedAt ?? 0) - (a.playedAt ?? 0),
    );
  }

  async get(id) {
    const db = await this.#dbPromise;
    const tx = db.transaction(STORE, "readonly");
    const result = await promisifyRequest(tx.objectStore(STORE).get(id));
    return result ?? null;
  }

  async setSummary(id, summary) {
    return this.#update(id, (item) => ({ ...item, summary }));
  }

  async markPlaying(id) {
    return this.#update(id, (item) => ({ ...item, status: STATUS.PLAYING }));
  }

  async markPlayed(id) {
    return this.#update(id, (item) => ({
      ...item,
      status: STATUS.PLAYED,
      playedAt: Date.now(),
    }));
  }

  async markSkipped(id) {
    return this.#update(id, (item) => ({
      ...item,
      status: STATUS.SKIPPED,
      playedAt: Date.now(),
    }));
  }

  // Reorders within the pending list using fractional positions — moving an
  // item only ever rewrites that one row, never its neighbors.
  async moveEarlier(id) {
    return this.#reorderRelative(id, -1);
  }

  async moveLater(id) {
    return this.#reorderRelative(id, 1);
  }

  async remove(id) {
    const db = await this.#dbPromise;
    const tx = db.transaction(STORE, "readwrite");
    tx.objectStore(STORE).delete(id);
    await promisifyTransaction(tx);
  }

  async #enqueue(candidate, opts, edge) {
    const positions = (await this.listPending()).map((item) => item.position);
    const position =
      edge === "next"
        ? (positions.length ? Math.min(...positions) : 0) - 1
        : (positions.length ? Math.max(...positions) : 0) + 1;
    const item = makeItem(candidate, { ...opts, position });

    const db = await this.#dbPromise;
    const tx = db.transaction(STORE, "readwrite");
    tx.objectStore(STORE).add(item);
    await promisifyTransaction(tx);
    return item.id;
  }

  async #listByStatus(status) {
    const db = await this.#dbPromise;
    const tx = db.transaction(STORE, "readonly");
    const index = tx.objectStore(STORE).index("by_status_position");
    const range = IDBKeyRange.bound([status, -Infinity], [status, Infinity]);
    const items = await promisifyRequest(index.getAll(range));
    return items.sort((a, b) => a.position - b.position);
  }

  async #reorderRelative(id, direction) {
    const pending = await this.listPending();
    const index = pending.findIndex((item) => item.id === id);
    if (index === -1) return;

    const targetIndex = index + direction;
    if (targetIndex < 0 || targetIndex >= pending.length) return;

    const neighbor = pending[targetIndex + direction];
    const boundaryPosition = pending[targetIndex].position;
    const newPosition = neighbor
      ? (boundaryPosition + neighbor.position) / 2
      : boundaryPosition + direction;

    await this.#update(id, (item) => ({ ...item, position: newPosition }));
  }

  async #update(id, updater) {
    const db = await this.#dbPromise;
    const tx = db.transaction(STORE, "readwrite");
    const store = tx.objectStore(STORE);
    const existing = await promisifyRequest(store.get(id));
    if (existing) store.put(updater(existing));
    await promisifyTransaction(tx);
  }
}
