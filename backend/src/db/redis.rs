use redis::{Client, aio::ConnectionManager};

use crate::config::RedisSettings;

pub async fn connect(cfg: &RedisSettings) -> redis::RedisResult<ConnectionManager> {
    let client = Client::open(cfg.url.as_str())?;
    ConnectionManager::new(client).await
}
