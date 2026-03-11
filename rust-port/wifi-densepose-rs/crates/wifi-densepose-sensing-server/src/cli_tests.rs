#[cfg(test)]
mod tests {
    use clap::Parser;
    use super::*;

    #[test]
    fn test_cli_default_values() {
        let cli = Cli::parse_from(["sensing-server"]);
        assert_eq!(cli.port, 3000);
        assert_eq!(cli.host, "0.0.0.0");
        assert!(!cli.headless);
    }

    #[test]
    fn test_cli_custom_port() {
        let cli = Cli::parse_from(["sensing-server", "--port", "8080"]);
        assert_eq!(cli.port, 8080);
    }

    #[test]
    fn test_cli_custom_host() {
        let cli = Cli::parse_from(["sensing-server", "--host", "127.0.0.1"]);
        assert_eq!(cli.host, "127.0.0.1");
    }

    #[test]
    fn test_cli_headless_mode() {
        let cli = Cli::parse_from(["sensing-server", "--headless"]);
        assert!(cli.headless);
    }

    #[test]
    fn test_cli_model_path() {
        let cli = Cli::parse_from(["sensing-server", "--model", "model.rvf"]);
        assert_eq!(cli.model, Some("model.rvf".to_string()));
    }

    #[test]
    fn test_cli_dataset_path() {
        let cli = Cli::parse_from(["sensing-server", "--dataset", "data/csi/"]);
        assert_eq!(cli.dataset, Some("data/csi/".to_string()));
    }

    #[test]
    fn test_cli_training_mode() {
        let cli = Cli::parse_from(["sensing-server", "--train", "--epochs", "100"]);
        assert!(cli.train);
        assert_eq!(cli.epochs, Some(100));
    }

    #[test]
    fn test_cli_embedding_mode() {
        let cli = Cli::parse_from(["sensing-server", "--embed"]);
        assert!(cli.embed);
    }

    #[test]
    fn test_cli_combined_flags() {
        let cli = Cli::parse_from([
            "sensing-server",
            "--port", "9000",
            "--host", "192.168.1.1",
            "--headless",
            "--model", "custom.rvf",
        ]);
        assert_eq!(cli.port, 9000);
        assert_eq!(cli.host, "192.168.1.1");
        assert!(cli.headless);
        assert_eq!(cli.model, Some("custom.rvf".to_string()));
    }
}
