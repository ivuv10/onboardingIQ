# OnboardIQ — Dockerfile
# Serves the static HTML application via Nginx
# Built for deployment via Coolify

FROM nginx:1.27-alpine

# Remove default Nginx welcome page
RUN rm -rf /usr/share/nginx/html/*

# Copy the application HTML
COPY index.html /usr/share/nginx/html/index.html

# Copy custom Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Expose port 80 - Coolify will route HTTPS to this
EXPOSE 80

# Health check - Coolify uses this to know the container is alive
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://localhost/ || exit 1

CMD ["nginx", "-g", "daemon off;"]
