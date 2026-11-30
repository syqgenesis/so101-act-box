#!/bin/zsh
# Run the trained ACT policy (box -> yellow circle) on the follower arm.
# Usage: ./run_act.sh [seconds] [checkpoint] [replan_every_n_steps]
#   ./run_act.sh               <- 30 s, last checkpoint (030000), replan every 100 steps (3.3 s)
#   ./run_act.sh 45 020000     <- try an earlier checkpoint
#   ./run_act.sh 30 last 30    <- replan every 30 steps (1 s): smoother, reacts more to the cameras
# Ctrl+C to stop. Leader arm is not used.
DURATION=${1:-30}
CKPT=${2:-last}
STEPS=${3:-100}

lerobot-rollout \
  --strategy.type=base \
  --policy.path=${CKPT_ROOT:-.}/outputs/train/act_box_43ep/checkpoints/$CKPT/pretrained_model \
  --policy.n_action_steps=$STEPS \
  --robot.type=so101_follower \
  --robot.port=${FOLLOWER_PORT:?set FOLLOWER_PORT} \
  --robot.id=my_follower \
  --robot.max_relative_target=10 \
  --robot.cameras="{front: {type: opencv, index_or_path: 0, width: 640, height: 480, fps: 30}, wrist: {type: opencv, index_or_path: 1, width: 640, height: 480, fps: 30}}" \
  --task="Put the blue box in the yellow circle" \
  --fps=30 \
  --duration=$DURATION
