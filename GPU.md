# GPU Setup

Steps to set up a GPU-enabled environment for vLLM and Kinference on Ubuntu 24.04,
with an EC2 `g6.xlarge` type.

## Install NVIDIA Driver

```sh
sudo lshw -c video                     # should list an NVIDIA L4

sudo apt update

sudo apt install -y ubuntu-drivers-common

sudo ubuntu-drivers list --gpgpu       # server drivers Ubuntu offers

sudo ubuntu-drivers install --gpgpu    # installs the recommended headless driver

dpkg -l | grep nvidia-headless         # note the version, e.g. 595

sudo apt install -y nvidia-utils-595-server   # nvidia-smi; must match that version

sudo reboot

nvidia-smi                             # should show the GPU and driver version
```

## Install NVIDIA Container Toolkit

```sh
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt update && sudo apt install -y nvidia-container-toolkit

sudo nvidia-ctk runtime configure --runtime=docker   # edits /etc/docker/daemon.json

sudo systemctl restart docker

docker run --rm --gpus all nvidia/cuda:12.9.0-base-ubuntu22.04 nvidia-smi
```
