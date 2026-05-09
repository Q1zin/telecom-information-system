<script setup lang="ts">
import { RouterLink, RouterView } from 'vue-router'
</script>

<template>
  <header>
    <nav>
      <RouterLink to="/">Главная</RouterLink>
      <RouterLink to="/login">Вход</RouterLink>
    </nav>
  </header>
  <main>
    <RouterView />
  </main>
</template>
