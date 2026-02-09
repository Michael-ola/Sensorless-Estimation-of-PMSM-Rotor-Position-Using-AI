# 🚗 Sensorless Rotor Position Estimation for PMSM Using AI

## 📌 Overview

This project presents a sensorless rotor position estimation framework for Permanent Magnet Synchronous Machines (PMSMs) using a Convolutional Neural Network (CNN) and compares its performance with a classical Extended Kalman Filter (EKF).

The main focus is on improving low-speed estimation accuracy, where conventional model-based observers typically suffer from poor observability due to weak back-EMF.

All simulations were implemented in MATLAB/Simulink with PLECS integration under realistic inverter-fed PMSM operating conditions.

This work was developed as part of the E-PiCo+ Erasmus Mundus Program and presented at the 2026 E-PiCo+ Winter School (École Centrale Nantes).

---

## 🎯 Objectives

- Develop a CNN-based estimator for PMSM rotor position
- Benchmark against an EKF-based observer
- Analyze performance across low, medium, and high speed regions
- Improve sensorless operation at low speed
- Evaluate offline and online performance

---

## ⚙️ System Architecture

The complete system consists of:

- Inverter-fed PMSM model (PLECS)
- Field-Oriented Control (FOC)
- α–β current and voltage measurements
- CNN-based rotor position estimator
- EKF-based observer (benchmark)
- Performance evaluation module

### Inputs to Estimators

- Stator currents: iα, iβ
- Stator voltages: vα, vβ

### Output

- Electrical rotor angle θ

---

## 🧠 CNN Estimator

### Features

- 1D Convolutional Neural Network
- Windowed time-series input
- Sine/Cosine angle representation
- Global Average Pooling
- Offline training and online deployment

### Training Configuration

| Parameter     | Value |
| ------------- | ----- |
| Optimizer     | Adam  |
| Learning Rate | 1e-3  |
| Batch Size    | 256   |
| Epochs        | 20    |
| Dropout       | 0.2   |

---

## 📊 EKF Benchmark

The EKF estimates rotor speed and position using:

- PMSM α–β model
- Current measurements
- Recursive linearization
- Kalman gain adaptation

Performance degradation at low speed is observed due to reduced back-EMF and weak observability.

---

## 📁 Dataset

The dataset was generated from time-domain simulations.

| Description    | Value     |
| -------------- | --------- |
| Total Samples  | 7,120,003 |
| Window Length  | 50        |
| Stride         | 80        |
| Total Windows  | 89,000    |
| Input Channels | 4         |

Target output is represented using sin(θ) and cos(θ).

---

## 📈 Results Summary

### Offline CNN Performance

| Speed Region | RMSE (rad) | MAE (rad) |
| ------------ | ---------- | --------- |
| Low          | 0.0716     | 0.0481    |
| Mid          | 0.0697     | 0.0556    |
| High         | 0.0912     | 0.0735    |

### Online Performance (CNN vs EKF)

| Region | CNN RMSE | EKF RMSE |
| ------ | -------- | -------- |
| Low    | 0.2316   | 2.5316   |
| Mid    | 0.2766   | 0.7467   |
| High   | 1.3868   | 0.6111   |

Key observations:

- CNN outperforms EKF significantly at low speed
- EKF performs better at high speed
- Complementary strengths are observed

---

## 🚀 Key Contributions

- AI-based solution for low-speed sensorless PMSM control
- Real-time CNN integration in Simulink
- Large-scale dataset generation
- Quantitative CNN vs EKF comparison
- Practical relevance for EV and industrial drives

---

## 💻 Software Requirements

- MATLAB (R2022a or later recommended)
- Simulink
- PLECS Blockset
- Deep Learning Toolbox
- Control System Toolbox

---

## ▶️ How to Run

1. Clone the repository:

```bash
git clone https://github.com/yourusername/pmsm-sensorless-ai.git
```
