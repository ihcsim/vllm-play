# GPU Setup

Steps to set up a GPU-enabled environment for vLLM and Kinference on Ubuntu 24.04,
with an EC2 `g6.xlarge` type.

## Install NVIDIA Driver

Confirm that the GPU is detected:

```sh
sudo lshw -c video                     # should list an NVIDIA L4
```

Install the headless driver and `nvidia-smi` utility:

```sh
sudo apt update

sudo apt install -y ubuntu-drivers-common

sudo ubuntu-drivers list --gpgpu       # server drivers Ubuntu offers

sudo ubuntu-drivers install --gpgpu

dpkg -l | grep nvidia-headless         # note the version, e.g. 595

sudo apt install -y nvidia-utils-595-server   # nvidia-smi; must match that version

sudo reboot
```

Should show the GPU and driver version:

```sh
nvidia-smi
```

## Install NVIDIA Container Toolkit

Install the toolkit with `apt`:

```sh
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt update && sudo apt install -y nvidia-container-toolkit
```

Configure Docker for use with the toolkit and set the `nvidia` runtime as
Docker's default runtime:

```sh
sudo nvidia-ctk runtime configure --runtime=docker --set-as-default --cdi.enabled

sudo nvidia-ctk config --set accept-nvidia-visible-devices-as-volume-mounts=true --in-place
```

See the updated configuration:

* For Docker, see `/etc/docker/daemon.json`
* For the NVIDIA container runtime, see `/etc/nvidia-container-runtime/config.toml`

Restart Docker and test the setup:

```sh
sudo systemctl restart docker
```

Confirm the Docker setup is working correctly:

```sh
docker run --rm -v /dev/null:/var/run/nvidia-container-devices/all ubuntu:24.04 nvidia-smi -L
```

## NVIDIA Device Plugin on nvkind

When installing the device plugin, add the `--set runtimeClassName=nvidia` value
to the `helm upgrade --install` command.

Pods running on `nvkind` cluster must have their `spec.runtimeClassName` set to
the `nvidia` runtime handler.

The host's Docker's default runtime doesn't carry over because these are two
separate runtime layers:

* Docker on the host runs the `nvkind` node containers. Its default is `nvidia`,
which is how the GPU gets into the node container.
* containerd inside each node runs your pods, with its own config, and `nvkind`
leaves runc as the default there.

To confirm the default runtime for containerd on the cluster node:

```sh
docker exec <worker-node-container> /bin/bash -c "containerd config dump | grep default_runtime_name"
```
