# Run this Dockerfile using:
# $ docker build --output type=tar,dest=out.tar . && tar -xf out.tar && rm out.tar

FROM ubuntu:26.04 AS build-stage
SHELL ["/bin/bash", "-c"]

RUN mkdir -p rmf_ws/src
WORKDIR /rmf_ws

RUN bash -c source /etc/os-release ; echo -n "$ID"
RUN apt-get update
RUN apt-get install --no-install-recommends --quiet --yes sudo
RUN DEBIAN_FRONTEND=noninteractive RTI_NC_LICENSE_ACCEPTED=yes apt-get install --no-install-recommends --quiet --yes curl ca-certificates locales lsb-release
RUN bash -c source /etc/lsb-release ; echo -n "$DISTRIB_CODENAME"
RUN bash -c set -eo pipefail && export ROS_APT_SOURCE_VERSION=$(curl -s https://api.github.com/repos/ros-infrastructure/ros-apt-source/releases/latest | grep -F "tag_name" | awk -F'"' '{print $4}') && ubuntu_codename=$(. /etc/os-release && echo ${UBUNTU_CODENAME:-${VERSION_CODENAME}}) && package_name="ros2-apt-source" && curl --fail --location --retry 3 --retry-delay 2 -o "/tmp/${package_name}.deb" "https://github.com/ros-infrastructure/ros-apt-source/releases/download/${ROS_APT_SOURCE_VERSION}/${package_name}_${ROS_APT_SOURCE_VERSION}.${ubuntu_codename}_all.deb" && sudo dpkg -i "/tmp/${package_name}.deb" && rm -f "/tmp/${package_name}.deb"
RUN apt-get update
RUN DEBIAN_FRONTEND=noninteractive RTI_NC_LICENSE_ACCEPTED=yes apt-get install --no-install-recommends --quiet --yes libssl-dev python3-dev clang lcov python3-rosinstall-generator python3-pip python3-pytest-cov python3-flake8-blind-except python3-flake8-class-newline python3-flake8-deprecated python3-pytest-repeat python3-pytest-rerunfailures ros-dev-tools python3-colcon-coveragepy-result python3-colcon-lcov-result python3-colcon-meson python3-colcon-mixin python3-importlib-metadata libclang-rt-dev
RUN rosdep init

RUN rosdep update


RUN apt update && sudo apt upgrade -y && sudo apt install -y ccache clang clang-tools lld wget python3-pip python3-colcon-coveragepy-result python3-colcon-lcov-result lcov ros-lyrical-rmw-cyclonedds-cpp build-essential


RUN vcs import --force --recursive src/ --input https://raw.githubusercontent.com/open-rmf/rmf/lyrical/rmf.repos

RUN rosdep install -r --from-paths src/rmf/rmf_ros2/rmf_fleet_adapter src/rmf/rmf_ros2/rmf_fleet_adapter_python src/rmf/rmf_ros2/rmf_task_ros2 src/rmf/rmf_ros2/rmf_traffic_ros2 src/rmf/rmf_ros2/rmf_websocket src/rmf/ament_cmake_catch2/ament_cmake_catch2 src/rmf/rmf_api_msgs/rmf_api_msgs src/rmf/rmf_battery/rmf_battery src/rmf/rmf_building_map_msgs/rmf_building_map_msgs src/rmf/rmf_internal_msgs/rmf_dispenser_msgs src/rmf/rmf_internal_msgs/rmf_door_msgs src/rmf/rmf_internal_msgs/rmf_fleet_msgs src/rmf/rmf_internal_msgs/rmf_ingestor_msgs src/rmf/rmf_internal_msgs/rmf_lift_msgs src/rmf/rmf_internal_msgs/rmf_reservation_msgs src/rmf/rmf_internal_msgs/rmf_site_map_msgs src/rmf/rmf_internal_msgs/rmf_task_msgs src/rmf/rmf_internal_msgs/rmf_traffic_msgs src/rmf/rmf_task/rmf_task src/rmf/rmf_task/rmf_task_sequence src/rmf/rmf_traffic/rmf_traffic src/rmf/rmf_utils/rmf_utils src/thirdparty/nlohmann_json_schema_validator_vendor src/thirdparty/pybind11_json_vendor --ignore-src --skip-keys 'rti-connext-dds-5.3.1 rti-connext-dds-6.0.1 rti-connext-dds-7.3.0 rti-connext-dds-7.7.0 ' --rosdistro lyrical -y

RUN colcon mixin add default https://raw.githubusercontent.com/colcon/colcon-mixin-repository/master/index.yaml
RUN colcon mixin update default
RUN source /opt/ros/lyrical/setup.sh && colcon build --packages-up-to rmf_fleet_adapter rmf_fleet_adapter_python rmf_task_ros2 rmf_traffic_ros2 rmf_websocket --event-handlers=console_cohesion+ --symlink-install
RUN apt list --installed > local_deps.txt

# Copy the local deps into a new stage so it can be exported to a zip file
# Reference: https://stackoverflow.com/a/61434517
FROM scratch AS export-stage
COPY --from=build-stage /rmf_ws/local_deps.txt /
