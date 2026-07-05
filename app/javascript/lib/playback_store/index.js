import { IndexedDBPlaybackStore } from "./indexed_db_store";

// The only import site callers should use — swapping in a server-backed
// store or a backup-sync decorator later means changing this function only.
let instance;

export function createPlaybackStore() {
  instance ??= new IndexedDBPlaybackStore();
  return instance;
}
