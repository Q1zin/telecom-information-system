use sqlx::{PgPool, postgres::PgPoolOptions};

use crate::config::PostgresSettings;

pub async fn connect(cfg: &PostgresSettings) -> sqlx::Result<PgPool> {
    PgPoolOptions::new()
        .max_connections(cfg.max_connections)
        .connect(&cfg.url())
        .await
}
