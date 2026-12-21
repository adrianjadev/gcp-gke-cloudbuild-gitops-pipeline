FROM python:3.11-slim

WORKDIR /app
RUN pip install --no-cache-dir flask==3.0.3
COPY app.py /app/app.py

# Security hardening: run container process as a non-root user
RUN useradd --create-home --uid 10001 appuser
USER appuser

EXPOSE 8080
ENTRYPOINT ["python"]
CMD ["/app/app.py"]
