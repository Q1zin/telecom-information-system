// Утилита: cargo run --example hash_password -- <password>
// Печатает argon2id PHC-строку, готовую к вставке в users.password_hash.

use argon2::{
    Argon2,
    password_hash::{PasswordHasher, SaltString, rand_core::OsRng},
};

fn main() {
    let password = std::env::args()
        .nth(1)
        .expect("usage: cargo run --example hash_password -- <password>");

    let salt = SaltString::generate(&mut OsRng);
    let hash = Argon2::default()
        .hash_password(password.as_bytes(), &salt)
        .expect("hash failed")
        .to_string();

    println!("{hash}");
}
