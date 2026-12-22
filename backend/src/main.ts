import 'reflect-metadata';
import fs from 'node:fs';
import path from 'node:path';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { APP_CONFIG } from './config';

async function bootstrap() {
  const app = await NestFactory.create(AppModule, { rawBody: true });
  app.enableCors();

  // Serve public website + user portal + RBAC admin panel directly from ../web
  // On AWS behind Nginx, Nginx can serve web/ directly with gzip/cache headers.
  const webDir = path.resolve(__dirname, '../../web');
  if (fs.existsSync(webDir)) {
    const expressApp = app.getHttpAdapter().getInstance();
    const express = require('express');
    expressApp.use(express.static(webDir));
  }

  await app.listen(APP_CONFIG.port);
  console.log(`BalKadam Server running at http://localhost:${APP_CONFIG.port}`);
  console.log(`  - Public Website : http://localhost:${APP_CONFIG.port}/index.html`);
  console.log(`  - User Portal    : http://localhost:${APP_CONFIG.port}/dashboard.html`);
  console.log(`  - RBAC Admin     : http://localhost:${APP_CONFIG.port}/admin.html`);
  console.log(`  - Health API     : http://localhost:${APP_CONFIG.port}/api/v1/health`);
}

bootstrap();
