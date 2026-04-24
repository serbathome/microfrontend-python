FROM nginx:1.27-alpine
RUN rm -f /etc/nginx/conf.d/default.conf
COPY nginx.aca.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
