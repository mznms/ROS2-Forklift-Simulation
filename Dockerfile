FROM osrf/ros:humble-desktop

SHELL ["/bin/bash", "-c"]
ENV DEBIAN_FRONTEND=noninteractive
ENV ROS_DISTRO=humble

# Base tools, GUI/X11 helpers, Gazebo-ROS integration
RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y \
    python3-pip python3-tk \
    python3-colcon-common-extensions \
    x11-apps \
    mesa-utils \
    libgl1-mesa-glx \
    libglib2.0-0 \
    git curl wget \
    ros-humble-gazebo-ros-pkgs \
    ros-humble-gazebo-plugins \
    ros-humble-gazebo-ros2-control && \
    rm -rf /var/lib/apt/lists/*

# Workspace setup
WORKDIR /ws
COPY . /ws

# Fix hard-coded host path in Makefile to match container workspace
RUN sed -i 's#/home/cangozpi/Desktop/forklift_ws#/ws#g' Makefile

# Install ROS 2 package dependencies listed in ros2_pkg_requirements.txt (best-effort)
RUN if [ -f ros2_pkg_requirements.txt ]; then \
    apt-get update && \
    xargs -a ros2_pkg_requirements.txt apt-get install -y || true && \
    rm -rf /var/lib/apt/lists/*; \
    fi

# Python dependencies (versions pinned for compatibility)
# Key points:
# - numpy pinned to 1.23.5 (compatible with gym==0.21.0 and many ROS tools)
# - matplotlib pinned to 3.5.3 to match that numpy
RUN python3 -m pip install --no-cache-dir \
    "numpy==1.23.5" \
    "matplotlib==3.5.3" \
    "gym==0.21.0" \
    "opencv-python==4.7.0.72" \
    "pybullet" \
    "tensorboard" \
    "tqdm" \
    "stable-baselines3==1.7.0" \
    "sb3-contrib==1.7.0"

# CPU-only PyTorch for RL components
RUN python3 -m pip install --no-cache-dir \
    "torch==1.13.1+cpu" \
    "torchvision==0.14.1+cpu" \
    --index-url https://download.pytorch.org/whl/cpu

# Build ROS 2 workspace
RUN source /opt/ros/${ROS_DISTRO}/setup.bash && \
    colcon build --symlink-install

# Environment setup for interactive shells
RUN echo "source /opt/ros/${ROS_DISTRO}/setup.bash" >> /root/.bashrc && \
    echo "source /ws/install/setup.bash" >> /root/.bashrc && \
    echo "export GAZEBO_PLUGIN_PATH=/usr/lib/x86_64-linux-gnu/gazebo-11/plugins:/ws/build/ros_gazebo_plugins:\$GAZEBO_PLUGIN_PATH" >> /root/.bashrc && \
    echo "export GAZEBO_MODEL_PATH=/ws:\$GAZEBO_MODEL_PATH" >> /root/.bashrc && \
    echo "export QT_X11_NO_MITSHM=1" >> /root/.bashrc

ENV QT_X11_NO_MITSHM=1

# Default command: drop into a ROS-ready shell
CMD ["bash", "-lc", "echo 'Env ready. Run: ros2 run forklift_gym_env gui_controller & ros2 launch forklift_robot demo_launch.launch.py'; exec bash"]
