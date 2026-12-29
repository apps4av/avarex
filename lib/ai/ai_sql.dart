/// Escapes model-controlled text before it reaches concatenated SQL helpers.
///
/// Database helpers stay unchanged. Doubling single quotes keeps a quote
/// inside the SQL string literal instead of ending it.
class AiSql {
  static String literal(String value) {
    return value.replaceAll("'", "''");
  }
}
