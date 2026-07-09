FROM ubuntu:24.04
ARG UBUNTU_CODENAME="noble"
ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8
ENV NETWORK_SECRET="admin@12532"
ENV ROOT_PASSWORD="root@123456"

RUN apt-get update && \
    apt-get install -y wget unzip curl git openssh-server dante-server nginx ca-certificates && \
    apt-get install -y libpcre3 libpcre3-dev libssl-dev libevent-dev libev-dev libc-ares-dev libsasl2-dev libsasl2-modules-gssapi-mit libsasl2-2 libsasl2-modules-db libsasl2-modules && \
    apt-get install -y python3 python3-pip python3-venv python3-dev net-tools locales fonts-powerline fonts-noto-cjk fonts-wqy-zenhei && \
    locale-gen en_US.UTF-8 && \
    rm -rf /var/lib/apt/lists/*

# ==================== 安装 EasyTier ==================== 
RUN wget -q https://github.com/EasyTier/EasyTier/releases/download/v2.2.4/easytier-linux-x86_64-v2.2.4.zip && \
    unzip easytier-linux-x86_64-v2.2.4.zip && \
    mv easytier-linux-x86_64/easytier-core /usr/local/bin/easytier-core && \
    chmod +x /usr/local/bin/easytier-core && \
    rm -rf easytier-linux-x86_64 easytier-linux-x86_64-v2.2.4.zip

# ==================== 安装 Node.js 24 ====================
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - \
    && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# ==================== 安装 Golang ====================
ENV GO_VERSION=1.24.0
ENV GOROOT=/usr/local/go
ENV GOPATH=/root/go
ENV PATH=$GOROOT/bin:$GOPATH/bin:$PATH

RUN wget -qO /tmp/go.tar.gz https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz \
    && tar -C /usr/local -xzf /tmp/go.tar.gz \
    && rm /tmp/go.tar.gz \
    && go env -w GO111MODULE=on

# ==================== 安装 Deno ====================
ENV DENO_INSTALL=/root/.deno
ENV PATH=$DENO_INSTALL/bin:$PATH
RUN curl -fsSL https://deno.land/install.sh | sh

# ==================== 安装 Claude Code ====================
RUN npm install -g @anthropic-ai/claude-code@latest \
    && mkdir -p /root/.claude

# ==================== 安装 Codex ====================
RUN npm install -g @openai/codex@latest \
    && mkdir -p /root/.codex   

# ==================== 安装 Docker CLI ====================
RUN curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg \
    && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list \
    && apt-get update \
    && apt-get install -y docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

# ==================== 安装 docker-compose ====================
RUN curl -SL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
    -o /usr/local/bin/docker-compose \
    && chmod +x /usr/local/bin/docker-compose    

# 备份原有 python 库
RUN mv /usr/lib/python3.12/EXTERNALLY-MANAGED /usr/lib/python3.12/EXTERNALLY-MANAGED.bak

# ===== 首页 =====
RUN mkdir -p /var/www/html
COPY index.html /var/www/html/index.html

COPY danted.conf /etc/danted.conf

# ==================== 配置 SSH ====================
RUN sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config && \
    ssh-keygen -A && \
    mkdir -p /run/sshd

# ==================== 配置 Nginx ====================
COPY proxy-server.conf /etc/nginx/sites-available/proxy-server.conf
RUN rm -f /etc/nginx/sites-enabled/default && \
    ln -s /etc/nginx/sites-available/proxy-server.conf /etc/nginx/sites-enabled/proxy-server.conf

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 7860

ENTRYPOINT ["/entrypoint.sh"]
