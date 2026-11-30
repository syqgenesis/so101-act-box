# SO-101 imitation learning: blue box → yellow circle

A single-task imitation-learning project on a low-cost SO-101 arm: record teleoperated demonstrations,
train an ACT policy, run it on the real arm, and work out why it fails.

Task string used for every episode: **"Put the blue box in the yellow circle"**.

## Setup

- **Robot:** SO-101 follower arm, driven by an SO-101 leader arm (leader–follower teleoperation).
- **Cameras:** two OpenCV cameras, 640×480 at 30 fps: `front` (overhead/scene) and `wrist` (gripper-mounted).
- **Recording:** [`scripts/record_box.sh`](scripts/record_box.sh) → `lerobot-record`, 45 s per episode, 20 s reset,
  `max_relative_target=10` as a safety cap on per-step joint motion.
- **Software:** [LeRobot](https://github.com/huggingface/lerobot) 0.6.2 (installed from the
  `Seeed-Projects/lerobot` fork at commit `4aaff99b`), trained on Apple Silicon (`device: mps`).

## Data

55 demonstrations were recorded in four sessions; 43 were kept and merged into the training set
(24,626 frames at 30 fps ≈ 13.7 min; episodes 418–1,350 frames, median 540).

| dataset | kind | episodes | frames |
|---|---|---:|---:|
| box_5ep_… | raw recording | 5 | 4,235 |
| box_10ep_… | raw recording | 10 | 7,193 |
| box_20ep_… | raw recording | 20 | 11,763 |
| box_20ep_b_… | raw recording | 20 | 10,689 |
| **box_43ep** | **merged training set** | **43** | **24,626** |

Intermediate merges (9, 16, 18, 27 episodes) are listed in [`data/datasets.csv`](data/datasets.csv).
The merged dataset's metadata (features, per-episode lengths, normalisation stats) is in [`data/meta/`](data/meta/).
The full videos and frame data (361 MB) are not yet published here.

[`figures/box_positions_43ep.jpg`](figures/box_positions_43ep.jpg) marks the box's start position in each of the
43 kept episodes, seen from the front camera. Positions are scattered around a ring with roughly one
demonstration per pose.

![Box start positions, 43 episodes](figures/box_positions_43ep.jpg)

## Training

Config: [`configs/act_box_43ep_train_config.json`](configs/act_box_43ep_train_config.json)
(full LeRobot dump) and [`configs/act_box_43ep_policy_config.json`](configs/act_box_43ep_policy_config.json).

| | |
|---|---|
| policy | ACT (CVAE + transformer), ResNet-18 backbone (ImageNet init) |
| parameters | 51,668,614 |
| inputs | joint state (6) + front and wrist images |
| chunk size | 100 actions (3.3 s at 30 fps) |
| steps | 30,000, batch 8, AdamW lr 1e-5, seed 1000 |
| checkpoints | every 5,000 steps |

## Running the policy

[`scripts/run_act.sh`](scripts/run_act.sh) runs `lerobot-rollout` with a chosen checkpoint and
`n_action_steps` (how many actions of each predicted 100-step chunk are executed before re-planning):

- default `100`: execute the whole chunk (re-plan every 3.3 s)
- `30`: re-plan every 1 s, so the policy reacts to the cameras more often

## What is mine vs third-party

**Mine:** the task and physical setup, all 55 teleoperated demonstrations and the choice of which 43 to keep,
the recording and rollout scripts, the training run and its configuration, the start-position map, the
wrist-camera collision guard in [`patches/so_follower_wrist_clash.patch`](patches/so_follower_wrist_clash.patch)
(clamps `elbow_flex + wrist_flex` below 113°, measured clash ≈120°), and the analysis in this README.

**Third-party (not in this repo):** LeRobot (Apache-2.0) — the ACT implementation, recording, training and
rollout CLIs, and SO-101 drivers. ACT is from Zhao et al., *Learning Fine-Grained Bimanual Manipulation with
Low-Cost Hardware* (RSS 2023). SO-101 hardware design is open-source (TheRobotStudio / Hugging Face).

## Reproduce

```bash
# 1. LeRobot 0.6.2, plus the local driver patch
git clone https://github.com/Seeed-Projects/lerobot && cd lerobot && git checkout 4aaff99b
git apply ../so101-act-box/patches/so_follower_wrist_clash.patch && pip install -e .

# 2. Record (ports are machine-specific)
FOLLOWER_PORT=/dev/tty.usbmodem... LEADER_PORT=/dev/tty.usbmodem... ./scripts/record_box.sh 50

# 3. Train with the same settings (full config in configs/act_box_43ep_train_config.json)
lerobot-train --dataset.repo_id=local/box_43ep --policy.type=act --policy.device=mps \
  --steps=30000 --batch_size=8 --save_freq=5000 --seed=1000 \
  --output_dir=outputs/train/act_box_43ep --job_name=act_box_43ep --policy.push_to_hub=false

# 4. Run on the arm: 30 s, last checkpoint, re-plan every 30 steps
FOLLOWER_PORT=/dev/tty.usbmodem... ./scripts/run_act.sh 30 last 30
```
