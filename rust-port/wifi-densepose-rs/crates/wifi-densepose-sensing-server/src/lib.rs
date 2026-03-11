//! WiFi-DensePose Sensing Server library.
//!
//! This crate provides:
//! - Vital sign detection from WiFi CSI amplitude data
//! - RVF (RuVector Format) binary container for model weights
//! - Real-time pose estimation from WiFi signals
//!
//! # Architecture (ADR-051)
//!
//! The sensing server is decomposed into focused modules:
//!
//! - **cli**: Command-line argument parsing and validation
//! - **state**: Application state management (transitional)
//! - **vital_signs**: Breathing and heart rate detection
//! - **rvf_container**: Model container format
//! - **rvf_pipeline**: RVF processing pipeline
//! - **graph_transformer**: Graph neural network for CSI
//! - **trainer**: Training pipeline
//! - **dataset**: Dataset loading and preprocessing
//! - **sona**: Sensor orchestration
//! - **sparse_inference**: Optimized inference engine
//! - **embedding**: Contrastive learning embeddings

pub mod cli;
pub mod state;
pub mod vital_signs;
pub mod rvf_container;
pub mod rvf_pipeline;
pub mod graph_transformer;
pub mod trainer;
pub mod dataset;
pub mod sona;
pub mod sparse_inference;
pub mod embedding;

#[cfg(test)]
mod cli_tests;

// Re-exports for convenience
pub use cli::Cli;
pub use state::AppStateInner;
