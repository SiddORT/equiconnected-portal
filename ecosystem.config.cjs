module.exports = {
  apps: [
    {
      name: "equiconnected-prod",
      cwd: "/var/www/app.equiconnected.com",
      script: "/var/www/app.equiconnected.com/.venv/bin/uvicorn",
      args: "app.main:app --app-dir backend --host 127.0.0.1 --port 3006",
      interpreter: "none",
      env: {
        NODE_ENV: "production"
      },
      autorestart: true,
      watch: false,
      max_memory_restart: "512M",
      time: true,
      out_file: "/var/www/app.equiconnected.com/logs/output.log",
      error_file: "/var/www/app.equiconnected.com/logs/error.log",
      log_file: "/var/www/app.equiconnected.com/logs/combined.log"
    }
  ]
};
