# Tênis App (Flutter)

Aplicativo de gestão de partidas de tênis: jogadores, partidas (com sets) e eventos.

## Arquitetura

```
lib/
  database/       SQLite (sqflite): criação das tabelas
  models/         Player, MatchModel/MatchSet, EventModel
  repositories/   CRUD no SQLite, marcando o que está pendente
  services/       SyncService (envia as pendências e baixa os dados da API)
  cubits/         estado das listas, formulários e sincronização
  views/          telas
  shell/          navegação principal + faixa de sincronização
```

### Offline-first

1. Toda leitura vem do SQLite.
2. Toda escrita vai primeiro para o SQLite com `sync_status` = `created`, `updated` ou `deleted`.
3. O `SyncCubit` chama o `SyncService` após cada alteração, ao abrir o app e sempre que a
   conexão volta (`connectivity_plus`).
4. O `SyncService` envia as pendências para a API e depois baixa o estado do servidor,
   sem sobrescrever registros que ainda têm alterações locais.

### Recurso nativo

Câmera e galeria (`image_picker`) para a foto do jogador. A foto fica salva no aparelho
e é enviada para a API (bucket da Neon) na sincronização.

## Rodando

```bash
# backend (na pasta backend)
npm run dev

# app — no iPhone use o IP do Mac na rede Wi-Fi
flutter run --dart-define=API_URL=http://<IP_DO_MAC>:3030
```

## Testes

```bash
flutter test
```
