# paperclip_coolify

Stack Docker Compose para implantar [Paperclip](https://github.com/paperclipai/paperclip) no [Coolify](https://coolify.io), com PostgreSQL, autenticação Better Auth e suporte ao Cursor Agent CLI.

**Autor:** [Thiago Blake](https://github.com/thiagoblake)

## O que inclui

- **paperclip** — imagem base `ghcr.io/paperclipai/paperclip:latest`, com Cursor CLI instalado e script de inicialização customizado
- **postgres** — PostgreSQL 16 Alpine com healthcheck
- Variáveis sensíveis externalizadas para o painel do Coolify (ou arquivo `.env` local)

## Pré-requisitos

- Coolify com suporte a Docker Compose, ou Docker Compose v2 local
- Domínio apontando para o servidor (HTTPS via proxy do Coolify)
- Segredos gerados com entropia alta (veja abaixo)

## Deploy no Coolify

1. Crie um novo recurso **Docker Compose** apontando para este repositório.
2. Configure o domínio público no Coolify (porta interna `3100`).
3. Em **Environment Variables**, defina:

| Variável | Descrição | Exemplo |
|----------|-----------|---------|
| `PAPERCLIP_AUTH_PUBLIC_BASE_URL` | URL pública completa (com `https://`) | `https://paperclip.seudominio.com` |
| `PAPERCLIP_ALLOWED_HOSTNAMES` | Hostname permitido (sem protocolo) | `paperclip.seudominio.com` |
| `BETTER_AUTH_SECRET` | Segredo Better Auth (sessões) | *(gerar)* |
| `PAPERCLIP_AGENT_JWT_SECRET` | Segredo JWT dos agentes | *(gerar)* |
| `POSTGRES_PASSWORD` | Senha do PostgreSQL | *(senha forte)* |

4. Faça o deploy. O serviço `paperclip` aguarda o `postgres` ficar saudável antes de subir.

Na **primeira inicialização**, o container gera `/paperclip/instances/default/config.json` a partir das variáveis de ambiente (modo `authenticated`, Postgres externo, URL pública explícita). Configs antigos criados por `onboard --yes` com `local_trusted` são detectados e regenerados automaticamente.

### Primeiro admin

Em modo `authenticated`, após o deploy verifique os logs do container. O Paperclip pode exibir uma URL de **board claim** para promover o primeiro usuário a admin. Acesse essa URL após criar sua conta.

### Gerar segredos

```bash
openssl rand -base64 32
```

Gere **dois valores distintos**: um para `BETTER_AUTH_SECRET` e outro para `PAPERCLIP_AGENT_JWT_SECRET`.

> `POSTGRES_PASSWORD` é usada tanto no serviço `postgres` quanto na `DATABASE_URL` do Paperclip — defina uma única vez.

## Desenvolvimento local

```bash
cp .env.example .env
# Edite .env com valores reais

docker compose up -d --build
```

A aplicação escuta em `http://localhost:3100` quando a porta for publicada manualmente. No compose padrão, a porta `3100` fica apenas exposta na rede interna (`expose`), como no Coolify.

## Estrutura

```
.
├── docker-compose.yml   # Serviços paperclip + postgres
├── Dockerfile           # Extensão da imagem oficial com Cursor CLI
├── start-paperclip.sh   # Entrypoint: onboard automático + servidor
├── .env.example         # Template de variáveis de ambiente
├── LICENSE              # MIT
└── README.md
```

## Variáveis fixas no compose

Estas já vêm configuradas no `docker-compose.yml` e normalmente não precisam ser alteradas:

| Variável | Valor |
|----------|-------|
| `PAPERCLIP_DEPLOYMENT_MODE` | `authenticated` |
| `PAPERCLIP_DEPLOYMENT_EXPOSURE` | `public` |
| `PAPERCLIP_AUTH_BASE_URL_MODE` | `explicit` |
| `SERVE_UI` | `true` |

## Licença

Copyright (c) 2026 [Thiago Blake](https://github.com/thiagoblake). Este projeto está sob a licença [MIT](LICENSE).

Paperclip é um projeto separado — consulte a licença do repositório [paperclipai/paperclip](https://github.com/paperclipai/paperclip).
