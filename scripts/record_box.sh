#!/bin/zsh
# Teleop recording: put the blue box in the yellow circle.
# Usage: ./record_box.sh [num_episodes] [dataset_name]
#   ./record_box.sh 2 box_test     <- short test first
#   ./record_box.sh 50             <- the real dataset
# Keys during recording: Right arrow = end episode early, Left arrow = redo episode, Esc = stop.
EPISODES=${1:-2}
NAME=${2:-so101_blue_box_to_yellow_circle}

lerobot-record \
  --robot.type=so101_follower \
  --robot.port=${FOLLOWER_PORT:?set FOLLOWER_PORT} \
  --robot.id=my_follower \
  --robot.max_relative_target=10 \
  --robot.cameras="{front: {type: opencv, index_or_path: 0, width: 640, height: 480, fps: 30}, wrist: {type: opencv, index_or_path: 1, width: 640, height: 480, fps: 30}}" \
  --teleop.type=so101_leader \
  --teleop.port=${LEADER_PORT:?set LEADER_PORT} \
  --teleop.id=my_leader \
  --dataset.repo_id=local/$NAME \
  --dataset.single_task="Put the blue box in the yellow circle" \
  --dataset.num_episodes=$EPISODES \
  --dataset.episode_time_s=45 \
  --dataset.reset_time_s=20 \
  --dataset.push_to_hub=false \
  --dataset.streaming_encoding=true \
  --dataset.encoder_threads=2 \
  --display_data=false
