use telecom_gts_backend::{config::Settings, server};

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    dotenvy::dotenv().ok();

    let settings = Settings::load()?;

    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| settings.app.log_level.clone().into()),
        )
        .json()
        .init();

    server::run(settings).await
}
