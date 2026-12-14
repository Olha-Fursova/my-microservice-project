
#!/bin/bash

set -e

echo "Checking development tools..."

sudo apt update

# Логіка встановлення Docker
if docker --version > /dev/null 2>&1; then
    echo "Docker is already installed."
else
    echo "Installing Docker..."
    sudo apt install -y docker.io
fi

# Логіка встановлення Docker Compose
if docker compose version > /dev/null 2>&1 || docker-compose --version > /dev/null 2>&1; then
    echo "Docker Compose is already installed."
else
    echo "Installing Docker Compose..."

    if apt-cache show docker-compose-v2 > /dev/null 2>&1; then
        sudo apt install -y docker-compose-v2
    else
        sudo apt install -y docker-compose
    fi
fi

# Логіка встановлення Python
if command -v python3 > /dev/null 2>&1; then
    echo "Python is already installed."
else
    echo "Installing Python..."
    sudo apt install -y python3
fi

# Перевірка версії Python
if python3 -c "import sys; sys.exit(sys.version_info < (3, 9))"; then
    echo "Python version is compatible."
else
    echo "Error: Python 3.9 or newer is required."
    exit 1
fi

# Логіка встановлення Django
if python3 -m django --version > /dev/null 2>&1; then
    echo "Django is already installed."
else
    VENV="$HOME/.venvs/dev-tools"

    if [ ! -x "$VENV/bin/python" ]; then
        sudo apt install -y python3-venv
        python3 -m venv "$VENV"
    fi

    if "$VENV/bin/python" -m django --version > /dev/null 2>&1; then
        echo "Django is already installed in the virtual environment."
    else
        echo "Installing Django..."
        "$VENV/bin/python" -m pip install Django
    fi
fi

echo "All development tools are installed successfully!"
