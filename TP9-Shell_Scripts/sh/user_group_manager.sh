#!/bin/bash

# Check root permission
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

# Ask for group name
while true; do
  read -p "Enter group name: " GROUP
  if getent group "$GROUP" > /dev/null; then
    echo "Group already exists. Try again."
  else
    groupadd "$GROUP"
    echo "Group created."
    break
  fi
done

# Ask for username
while true; do
  read -p "Enter username: " USER
  if getent passwd "$USER" > /dev/null; then
    echo "User already exists. Try again."
  else
    useradd -m -s /bin/bash -g "$GROUP" "$USER"
    echo "User created."
    break
  fi
done

# Set password
passwd "$USER"

# Create directory at root
DIR="/$USER"
mkdir "$DIR"

# Set ownership
chown "$USER:$GROUP" "$DIR"

# Set permissions (rwx for owner & group, sticky bit)
chmod 1770 "$DIR"

echo "User and group setup completed successfully!"
