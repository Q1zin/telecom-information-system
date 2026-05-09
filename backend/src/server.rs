use std::net::SocketAddr;

use axum::Router;
use tower_http::trace::TraceLayer;

use crate::{api, config::Settings, db, state::AppState};

pub async fn run(settings: Settings) -> anyhow::Result<()> {
    let pg_pool = db::pool::connect(&settings.postgres).await?;
    sqlx::migrate!("./migrations").run(&pg_pool).await?;

    let redis = db::redis::connect(&settings.redis).await?;

    let state = AppState {
        settings: settings.clone(),
        pg: pg_pool,
        redis,
    };

    let app: Router = Router::new()
        .merge(api::router(state.clone()))
        .layer(TraceLayer::new_for_http());

    let addr: SocketAddr = format!("{}:{}", settings.app.host, settings.app.port).parse()?;
    tracing::info!(%addr, "starting telecom_gts backend");

    let listener = tokio::net::TcpListener::bind(addr).await?;
    axum::serve(listener, app).await?;
    Ok(())
}
