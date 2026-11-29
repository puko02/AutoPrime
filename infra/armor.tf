# ==============================================================================
# Proteção de Borda (WAF + Rate Limiting) — Google Cloud Armor
# Mitiga ataques de Camada 7 (SQLi, XSS, Brute-Force e HTTP Flood) no Load Balancer
# ==============================================================================

resource "google_compute_security_policy" "autoprime_waf" {
  name        = "autoprime-waf-policy"
  project     = var.project_id
  description = "Política Cloud Armor com WAF (OWASP SQLi/XSS) e Rate Limiting para o AutoPrime"

  # Regra 1: Bloqueio de SQL Injection (OWASP ModSecurity CRS)
  rule {
    action   = "deny(403)"
    priority = 1000
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('sqli-v33-stable')"
      }
    }
    description = "Bloqueia tentativas de SQL Injection (OWASP CRS)"
  }

  # Regra 2: Bloqueio de Cross-Site Scripting (XSS)
  rule {
    action   = "deny(403)"
    priority = 1100
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('xss-v33-stable')"
      }
    }
    description = "Bloqueia tentativas de Cross-Site Scripting (XSS)"
  }

  # Regra 3: Rate Limiting contra força bruta e flood L7 (100 req/min por IP)
  rule {
    action   = "throttle"
    priority = 1200
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    rate_limit_options {
      conform_action = "allow"
      exceed_action  = "deny(429)"
      enforce_on_key = "IP"
      rate_limit_threshold {
        count        = 100
        interval_sec = 60
      }
    }
    description = "Limita requisições por IP a 100/minuto (HTTP 429 ao exceder)"
  }

  # Regra padrão: permite tráfego legítimo que passou pelas verificações anteriores
  rule {
    action   = "allow"
    priority = 2147483647
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    description = "Regra padrão: permite tráfego legítimo"
  }
}
