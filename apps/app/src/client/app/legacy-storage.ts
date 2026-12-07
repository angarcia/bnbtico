// Marcas anteriores: solo podemos limpiar datos del mismo origen. El dominio nuevo comienza con almacenamiento vacío.
// Las cuentas y las casas de Supabase se conservan; el probador vuelve a entrar en el dominio nuevo.
const LEGACY = /^(?:bnbtico|3bstays)/;

type Stores = {
  localStorage?: Storage;
  sessionStorage?: Storage;
  indexedDB?: Pick<IDBFactory, "deleteDatabase">;
};

function clear(storage: Storage | undefined) {
  if (!storage) return;
  try {
    const keys: string[] = [];
    for (let i = 0; i < storage.length; i++) {
      const key = storage.key(i);
      if (key && LEGACY.test(key)) keys.push(key);
    }
    for (const key of keys) storage.removeItem(key);
  } catch {
    // Almacenamiento bloqueado (modo privado, permisos): no hay nada que limpiar.
  }
}

export function clearLegacyStorage(stores: Stores = globalThis as Stores) {
  clear(stores.localStorage);
  clear(stores.sessionStorage);
  for (const name of ["bnbtico", "3bstays"]) {
    try {
      stores.indexedDB?.deleteDatabase(name);
    } catch {
      // Sin IndexedDB: nada que borrar.
    }
  }
}
