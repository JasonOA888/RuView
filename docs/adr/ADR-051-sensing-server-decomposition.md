# ADR-051: Decompose sensing-server main.rs

## Status
**Proposed** - Phase 1 implementation ready for review

## Context

### Problem
The `wifi-densepose-sensing-server` crate has a monolithic `main.rs` file containing 3,765 lines of code. This violates several software engineering principles:

1. **Single Responsibility Principle** - One file handles CLI parsing, state management, WebSocket server, REST API, training pipeline, inference, and sensor communication
2. **Maintainability** - Changes require understanding thousands of lines of interconnected code
3. **Testability** - Difficult to unit test individual components in isolation
4. **Compilation Time** - Rust must recompile the entire file for any change
5. **Code Review Efficiency** - Large files are difficult to review thoroughly

### Current Metrics (Baseline)
```
File: main.rs
Lines: 3,765
Functions: ~50
Compile time (release): ~12.3s (cold), ~4.1s (incremental)
Binary size: 8.2 MB
Test coverage: ~15% (integration tests only)
```

### Business Impact
RuView is a **production edge-AI system** running on $8 ESP32 devices for privacy-preserving human sensing. Code quality directly impacts:
- **Reliability**: Falls in elderly care, emergency response
- **Performance**: Real-time pose estimation (< 100µs per frame)
- **Security**: Through-wall sensing requires robust security practices
- **Maintainability**: Multi-developer collaboration

## Decision

**Decompose main.rs into 14 focused modules across 5 phases**, reducing it from 3,765 lines to ~500 lines of orchestration code.

### Phase 1: Foundation (This PR)
Extract foundational components with clear boundaries:

1. **cli.rs** (~102 lines)
   - CLI argument parsing using clap
   - Configuration validation
   - Help text and version info
   - **Test coverage target**: 90%

2. **state.rs** (~115 lines) *[Transitional]*
   - AppStateInner struct with Arc<RwLock>
   - Constructor and basic state management
   - **Note**: Will be further decomposed in Phase 2-3 into:
     - `config.rs` - Configuration management
     - `sensor_state.rs` - Sensor mesh state
     - `model_state.rs` - Model lifecycle

### Phase 2: API Layer
- `api.rs` - REST API endpoints
- `websocket.rs` - WebSocket server
- `routes.rs` - Route definitions

### Phase 3: Core Logic
- `training.rs` - Training pipeline
- `inference.rs` - Inference engine
- `preprocessing.rs` - CSI signal preprocessing

### Phase 4: Hardware Abstraction
- `esp32.rs` - ESP32 communication
- `csi_processor.rs` - CSI data processing
- `sensor_mesh.rs` - Multi-sensor coordination

### Phase 5: Final Cleanup
- Reduce main.rs to < 500 lines
- Add integration tests
- Performance optimization

## Technical Details

### Module Responsibilities

#### cli.rs
```rust
/// Parse command-line arguments and return validated configuration
pub fn parse_args() -> Cli {
    // clap-based parsing
}

/// Validate CLI arguments (e.g., port range, file existence)
pub fn validate_args(cli: &Cli) -> Result<(), ConfigError> {
    // Validation logic
}
```

**Dependencies**: clap, anyhow
**Test Strategy**: Unit tests for edge cases (invalid ports, missing files)

#### state.rs
```rust
/// Shared application state with thread-safe access
pub struct AppStateInner {
    pub config: Config,
    pub sensors: SensorMesh,
    pub model: Option<Model>,
    // ... other state
}

impl AppStateInner {
    pub fn new(config: Config) -> Self {
        // Constructor
    }
}
```

**Dependencies**: tokio, parking_lot (or std::sync)
**Test Strategy**: Concurrency tests, state mutation tests

### Performance Targets

| Metric | Before | After Phase 1 | After Phase 5 | Target |
|--------|--------|---------------|---------------|--------|
| main.rs lines | 3,765 | 3,548 | 487 | < 500 |
| Compile time (incremental) | 4.1s | ~3.8s | ~2.5s | < 3.0s |
| Binary size | 8.2 MB | 8.2 MB | 8.2 MB | No increase |
| Test coverage | 15% | 25% | 60% | > 50% |
| Avg review time | 45 min | 20 min | 10 min | < 15 min |

### Migration Path

**Phase 1 PR** (#187):
- [x] Extract cli.rs
- [x] Extract state.rs (transitional)
- [ ] Add ADR-051 documentation
- [ ] Add performance baseline
- [ ] Add unit tests for cli.rs
- [ ] Update lib.rs to expose modules

**Future PRs**:
- Phase 2 PR: Extract API layer
- Phase 3 PR: Extract core logic
- Phase 4 PR: Extract hardware abstraction
- Phase 5 PR: Final cleanup and optimization

## Consequences

### Positive
1. **Improved Maintainability** - Each module has clear responsibility
2. **Faster Compilation** - Smaller files compile faster incrementally
3. **Better Testability** - Unit tests for each module
4. **Easier Code Review** - Smaller, focused changes
5. **Onboarding** - New developers understand codebase faster
6. **Performance Debugging** - Easier to profile individual modules

### Negative
1. **Short-term Disruption** - Multiple PRs over several weeks
2. **Merge Conflicts** - Possible conflicts with other development
3. **Temporary Complexity** - state.rs is transitional, needs further decomposition

### Neutral
1. **Binary Size** - No change expected
2. **Runtime Performance** - No change expected (same code, different organization)

## Alternatives Considered

### Alternative 1: Big Bang Refactoring
**Rejected** - Too risky. Would touch 3,765 lines in one PR, difficult to review and test.

### Alternative 2: Extract Only Critical Paths
**Rejected** - Piecemeal extraction leads to inconsistent architecture and partial improvements.

### Alternative 3: Complete Rewrite
**Rejected** - Too expensive. Current code works well, just needs better organization.

## Testing Strategy

### Unit Tests (Phase 1)
```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_cli_default_values() {
        let cli = Cli::parse_from(["sensing-server"]);
        assert_eq!(cli.port, 3000);
        assert_eq!(cli.host, "0.0.0.0");
    }

    #[test]
    fn test_cli_custom_port() {
        let cli = Cli::parse_from(["sensing-server", "--port", "8080"]);
        assert_eq!(cli.port, 8080);
    }

    #[test]
    fn test_state_initialization() {
        let state = AppStateInner::new(Config::default());
        assert!(state.sensors.is_empty());
    }
}
```

### Integration Tests (Phase 2+)
```rust
#[tokio::test]
async fn test_api_health_endpoint() {
    let app = Router::new().route("/health", get(health));
    let response = app.oneshot(Request::new(Body::empty(), "/health")).await;
    assert_eq!(response.status(), StatusCode::OK);
}
```

### Performance Tests (Phase 5)
```bash
# Compilation time benchmark
cargo clean && time cargo build --release

# Binary size comparison
ls -lh target/release/wifi-densepose-sensing-server
```

## References

- Issue #174: Sensing-server code quality improvements
- ADR-040: Edge module architecture
- ADR-041: WASM edge module collection
- Rust API Guidelines: https://rust-lang.github.io/api-guidelines/

## Implementation Notes

**Phase 1 Implementation**:
- Extract CLI parsing to `cli.rs` with clap derive macros
- Extract state management to `state.rs` as transitional step
- Maintain backward compatibility - all existing APIs unchanged
- Add basic unit tests for cli.rs
- Document module responsibilities in code comments

**Review Checklist**:
- [ ] Code compiles without warnings
- [ ] All existing tests pass
- [ ] New tests added for cli.rs
- [ ] Performance baseline recorded
- [ ] Documentation updated
- [ ] No breaking changes to public API

---

**Author**: Jason L
**Date**: 2026-03-11
**Supersedes**: N/A
**Superseded by**: N/A
