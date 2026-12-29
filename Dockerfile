# Sử dụng base image Java 17 JRE nhẹ (Alpine) cho môi trường Production
FROM eclipse-temurin:17-jre-alpine

# Thiết lập thư mục làm việc bên trong container
WORKDIR /app

# Tạo user không có quyền root để tăng cường bảo mật (Least Privilege)
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# Copy file .jar từ artifacts của stage build vào container
COPY target/*.jar app.jar

# Chuyển quyền sở hữu file cho appuser
RUN chown appuser:appgroup app.jar

# Chạy container dưới quyền appuser
USER appuser

# Mở cổng mặc định của Microservice
EXPOSE 8080

# Khởi chạy ứng dụng
ENTRYPOINT ["java", "-jar", "app.jar"]
