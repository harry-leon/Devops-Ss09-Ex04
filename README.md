# Bài tập 4: Đẩy Docker Image lên Docker Hub thông qua GitLab CI

- **Môn học:** Linux / DevOps
- **Chủ đề:** Containerization & CI/CD Pipeline (Docker-in-Docker, GitLab CI/CD Variables, Docker Hub)
- **Môi trường thực nghiệm:** GitLab CI/CD Runner (`docker:latest` + `docker:dind`), Docker Hub Registry

---

## Giai đoạn 1: Phân tích yêu cầu đề bài

### 1. Mục tiêu cốt lõi (Objective)
- Hiểu và vận dụng cơ chế **Docker-in-Docker (DinD)** để build Docker image ngay bên trong GitLab CI Pipeline.
- Sử dụng **GitLab CI/CD Variables** (`$DOCKER_USERNAME`, `$DOCKER_PASSWORD`) để bảo mật thông tin xác thực Registry, tuyệt đối không hard-code vào mã nguồn.
- Tự động hóa quy trình lấy artifact `.jar` từ stage `build`, đóng gói thành Docker image và `docker push` lên Docker Hub.

### 2. Công cụ & Công nghệ bắt buộc
- **GitLab CI/CD** (`.gitlab-ci.yml`)
- **Docker & Docker-in-Docker** (`docker:latest`, `docker:dind`)
- **Docker Hub** (Tài khoản cá nhân & Repository trống)
- **Maven / Java 17** (`maven:3.9.6-eclipse-temurin-17` cho stage `build`)

### 3. Ràng buộc kỹ thuật & Bảo mật
- **Không hard-code credentials:** Mọi thông tin đăng nhập phải được lưu trong **Settings > CI/CD > Variables** trên GitLab, bật chế độ **Masked** (ẩn trong job logs) cho `DOCKER_PASSWORD`.
- **Least Privilege trong Container:** `Dockerfile` tạo user `appuser` (non-root) để chạy ứng dụng Java thay vì chạy bằng `root`.
- **Bảo mật đăng nhập CLI:** Sử dụng `--password-stdin` thay vì truyền password trực tiếp qua flag `-p` để tránh lộ mật khẩu trong process list hoặc log.

### 4. Tiêu chí kiểm thử & Kết quả mong đợi
- Pipeline chạy thành công cả 2 stage: `build_jar` -> `dockerize_and_push`.
- Job log hiển thị `Login Succeeded`, build image thành công và push tag `$CI_COMMIT_SHORT_SHA` cùng `latest` lên Docker Hub.
- Trên Docker Hub Repository xuất hiện image mới với tag tương ứng.

### 5. Danh sách tệp tin nộp bài
- `.gitlab-ci.yml`: Cấu hình pipeline hoàn chỉnh.
- `Dockerfile`: Cấu hình đóng gói file `.jar` thành image.
- `README.md`: Báo cáo thực hành chuẩn học thuật.
- Ảnh chụp màn hình:
  - `gitlab_variables.png`: Cài đặt `DOCKER_USERNAME` và `DOCKER_PASSWORD` trên GitLab.
  - `dockerhub_repo.png`: Repository trên Docker Hub chứa image vừa push.

---

## Giai đoạn 2: Thực hành từng bước (Step-by-Step Lab Steps)

### Bước 1: Tạo Repository trên Docker Hub
1. Đăng nhập vào [Docker Hub](https://hub.docker.com/).
2. Chọn **Create Repository**, đặt tên (ví dụ: `microservice-app`), chọn chế độ **Public** hoặc **Private**, sau đó nhấn **Create**.
3. (Khuyên dùng) Tạo **Access Token** trong **Account Settings > Security > New Access Token** để dùng thay cho mật khẩu chính.

### Bước 2: Cấu hình CI/CD Variables trên GitLab
1. Truy cập vào Project trên GitLab -> **Settings** -> **CI/CD** -> mở rộng mục **Variables**.
2. Thêm biến thứ nhất:
   - **Key:** `DOCKER_USERNAME`
   - **Value:** `<username_dockerhub_cua_ban>`
   - **Flags:** Bỏ chọn *Protect variable* nếu chạy trên nhánh không protected, hoặc giữ nguyên nếu chạy trên `main`/`master`.
3. Thêm biến thứ hai:
   - **Key:** `DOCKER_PASSWORD`
   - **Value:** `<password_hoac_access_token>`
   - **Flags:** Chọn **Mask variable** để GitLab tự động che giá trị trong log.

### Bước 3: Cấu hình `.gitlab-ci.yml` và `Dockerfile`
- File [`.gitlab-ci.yml`](./.gitlab-ci.yml) định nghĩa 2 stage:
  - `build_jar`: Biên dịch mã nguồn bằng Maven và xuất `target/*.jar` làm `artifacts`.
  - `dockerize_and_push`: Sử dụng `docker:latest` kết hợp service `docker:dind`, nhận artifact từ `build_jar`, đăng nhập Docker Hub bằng `$DOCKER_USERNAME` và `$DOCKER_PASSWORD`, sau đó `docker build` và `docker push`.

---

## Giai đoạn 3: Kiểm thử & Minh chứng (Verification & Evidence)

1. Push code lên nhánh `main` hoặc `master` trên GitLab để kích hoạt Pipeline:
   ```bash
   git add .
   git commit -m "ci: add dockerize stage to build and push image to Docker Hub"
   git push origin master
   ```
2. Vào **Build > Pipelines** trên GitLab, kiểm tra job `dockerize_and_push` chạy xanh (Passed).
3. Kiểm tra lại trên Docker Hub Repository để xác nhận tag image đã được đẩy lên thành công.

---

## Giai đoạn 4: Góc mở rộng & Câu hỏi phỏng vấn chuyên môn

1. **Tại sao phải dùng `docker:dind` (Docker-in-Docker) trong GitLab CI?**
   - Vì GitLab Runner thường chạy các job bên trong container. Để thực hiện lệnh `docker build` hoặc `docker push` bên trong một container, ta cần một Docker daemon độc lập chạy song song (service `docker:dind`) hoặc mount Docker socket từ host.
2. **Tại sao nên dùng `echo "$DOCKER_PASSWORD" | docker login --password-stdin` thay vì `docker login -p $DOCKER_PASSWORD`?**
   - Truyền mật khẩu qua `-p` có thể khiến mật khẩu bị lộ qua lệnh `ps aux` trên hệ thống hoặc cảnh báo bảo mật từ Docker CLI. `--password-stdin` đọc mật khẩu an toàn từ standard input.
3. **Làm thế nào để tối ưu kích thước Docker image cho ứng dụng Java?**
   - Sử dụng base image JRE nhẹ như `eclipse-temurin:17-jre-alpine` thay vì JDK đầy đủ, hoặc áp dụng **Multi-stage build** để chỉ giữ lại file `.jar` và runtime cần thiết.
