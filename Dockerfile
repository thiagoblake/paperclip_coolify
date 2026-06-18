FROM ghcr.io/paperclipai/paperclip:latest

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates bash \
    && rm -rf /var/lib/apt/lists/*

USER node

ENV HOME=/paperclip
ENV PATH="/paperclip/.local/bin:/home/node/.local/bin:${PATH}"

RUN mkdir -p /paperclip/.local/bin /home/node/.local/bin

# Instala Cursor CLI / agent
RUN curl -fsSL https://cursor.com/install | bash || true

# Garante que o PATH esteja nos arquivos de shell
RUN echo 'export PATH="$HOME/.local/bin:/paperclip/.local/bin:$PATH"' >> /paperclip/.profile \
    && echo 'export PATH="$HOME/.local/bin:/paperclip/.local/bin:$PATH"' >> /paperclip/.bashrc \
    && echo 'export PATH="$HOME/.local/bin:/paperclip/.local/bin:$PATH"' >> /home/node/.profile \
    && echo 'export PATH="$HOME/.local/bin:/paperclip/.local/bin:$PATH"' >> /home/node/.bashrc

# Wrapper de inicialização
COPY start-paperclip.sh /usr/local/bin/start-paperclip.sh

USER root
RUN chmod +x /usr/local/bin/start-paperclip.sh
USER node

ENTRYPOINT ["/usr/local/bin/start-paperclip.sh"]