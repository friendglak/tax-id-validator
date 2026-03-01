# Tax Identification Number Validation API — Interview Brief

## Reglas del Interview

- Al menos un commit por sección con el nombre de la sección: `"Completed: 'PT1: Basic Format'"`
- Trátalo como tickets reales del día a día, incluyendo unit/integration tests apropiados
- **LLMs y herramientas de autocompletado están prohibidas** (Copilot, ChatGPT, etc.) \*\*Ayudame a que trate de ser hecho por mi"
- Completa PT1 → PT2 → PT3 en orden
- Al finalizar ejecuta `bin/finish-interview.sh` y envía el tarball resultante

---

## PT1: Basic Format

### Contexto

Un TIN (Tax Identification Number) es un identificador único emitido por gobiernos para contribuyentes y empresas. La validación correcta es crítica: un TIN inválido puede hacer al vendedor responsable de impuestos no pagados.

### Formatos requeridos

| País      | ISO | Tipo     | Nombre                     | Formato                     | Ejemplo         |
| --------- | --- | -------- | -------------------------- | --------------------------- | --------------- |
| Australia | AU  | `au_abn` | Australian Business Number | NN NNN NNN NNN (11 dígitos) | 10 120 000 004  |
| Australia | AU  | `au_acn` | Australian Company Number  | NNN NNN NNN (9 dígitos)     | 101 200 000     |
| Canada    | CA  | `ca_gst` | Canada GST Number          | NNNNNNNNNRT0001 (9+sufijo)  | 123456789RT0001 |
| India     | IN  | `in_gst` | Indian GST Number          | NNXXXXXXXXXXNAN (15 chars)  | 22BCDEF1G2FH1Z5 |

> **Notación:** N = dígito numérico, A = letra, X = alfanumérico. Cualquier otro carácter es un literal que puede omitirse en el input.

### API Spec

**Response schema:**

```yaml
valid: boolean
tin_type: enum [au_abn, au_acn, ca_gst, in_gst]
formatted_tin: string
errors: array of strings
```

### Casos de prueba

| Input País | Input Número      | Output `formatted_tin` |
| ---------- | ----------------- | ---------------------- |
| CA         | `123456789`       | `123456789RT0001`      |
| CA         | `123456789RT0001` | `123456789RT0001`      |
| AU         | `10120000004`     | `10 120 000 004`       |
| AU         | `10 120 000 004`  | `10 120 000 004`       |

---

## PT2: Enhanced Format — ABN Algorithm

### Objetivo

Implementar validación algorítmica para el ABN australiano según la especificación del gobierno australiano.

### Reglas del algoritmo ABN

1. Restar 1 al primer dígito
2. Multiplicar cada dígito por su peso posicional: `[10, 1, 3, 5, 7, 9, 11, 13, 15, 17, 19]`
3. Sumar todos los resultados
4. El ABN es válido si la suma es divisible entre 89

### Casos de prueba adicionales

| ABN           | Resultado                        |
| ------------- | -------------------------------- |
| `10000000000` | válido                           |
| `10120000004` | válido                           |
| `10120000005` | **inválido** (falla el checksum) |

---

## PT3: External Validation — ABN Web Service

### Objetivo

Integrar con el servidor mock del ABN Web Service (incluido en el repo) para validar que el negocio esté **registrado para GST**.

### Server mock

```bash
bin/abn_query_server.rb  # corre en localhost:8080
```

**Request de ejemplo:**

```bash
curl localhost:8080/queryABN?abn=10000000000
```

**Response XML:**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<abn_response>
  <request>
    <identifiersearchrequest>
      <abn>10000000000</abn>
    </identifiersearchrequest>
  </request>
  <response>
    <dateRegisterLastUpdated>2024-04-01</dateRegisterLastUpdated>
    <dateTimeRetrieved>2024-04-26T10:21:16-07:00</dateTimeRetrieved>
    <businessEntity>
      <abn>10000000000</abn>
      <status>Active</status>
      <entityType>Company</entityType>
      <organisationName>Example Company Pty</organisationName>
      <goodsAndServicesTax>false</goodsAndServicesTax>
      <effectiveTo>2024-09-01</effectiveTo>
      <address>
        <stateCode>NSW</stateCode>
        <postcode>2001</postcode>
      </address>
    </businessEntity>
  </response>
</abn_response>
```

### Regla de negocio

Un ABN es válido **solo si** `goodsAndServicesTax === true`.

### Propiedades adicionales en response

```yaml
business_registration:
  name: string
  address: string
```

### Casos de prueba adicionales

| ABN           | Resultado                                                         |
| ------------- | ----------------------------------------------------------------- |
| `10000000000` | inválido — no está registrado en GST                              |
| `10120000004` | válido                                                            |
| `53004085616` | inválido — server 500 → `"registration API could not be reached"` |
| `51824753556` | inválido — server 404 → `"business is not registered"`            |

---

---

# Prompt para desarrollar la prueba

```
Eres un desarrollador backend experimentado. Debes implementar una API de validación
de TINs (Tax Identification Numbers) para múltiples países. A continuación tienes las
especificaciones completas divididas en 3 fases. Implementa cada fase completamente
antes de pasar a la siguiente y haz un commit al finalizar cada una.

---

## Stack sugerido

Usa el lenguaje/framework que mejor domines (Ruby on Rails, Node.js/Express, etc.).
Incluye tests unitarios e de integración apropiados para cada fase.

---

## FASE 1 — Validación de Formato Básico

Crea un endpoint que reciba un número TIN y un código de país, y devuelva si es válido
o no.

### Formatos a implementar:

- **au_abn** (Australia): 11 dígitos numéricos → formatear como "NN NNN NNN NNN"
- **au_acn** (Australia): 9 dígitos numéricos → formatear como "NNN NNN NNN"
- **ca_gst** (Canada): 9 dígitos, agregar sufijo "RT0001" si no está presente → "NNNNNNNNNRT0001"
- **in_gst** (India): 15 caracteres con formato NNXXXXXXXXXXNAN

El input puede venir con o sin los espacios/literales del formato. Debes limpiar el input
antes de validar.

### Response esperado:

{
  "valid": true,
  "tin_type": "au_abn",
  "formatted_tin": "10 120 000 004",
  "errors": []
}

Commit con mensaje: "Completed: 'PT1: Basic Format'"

---

## FASE 2 — Validación Algorítmica del ABN

Implementa el algoritmo de validación del ABN australiano:

1. Restar 1 al primer dígito del ABN
2. Multiplicar cada dígito por su peso: [10, 1, 3, 5, 7, 9, 11, 13, 15, 17, 19]
3. Sumar todos los productos
4. Si la suma es divisible entre 89 → válido

Si el ABN falla este check, incluir en errors: "invalid checksum" (o mensaje descriptivo).

Casos a cubrir con tests:
- 10000000000 → válido
- 10120000004 → válido
- 10120000005 → inválido

Commit: "Completed: 'PT2: Enhanced Format'"

---

## FASE 3 — Validación Externa vía ABN Web Service

Integra con un servidor externo en localhost:8080 que expone:

  GET /queryABN?abn={abn}

Parsea el XML de respuesta y valida que <goodsAndServicesTax> sea true. Si no lo es,
el ABN es inválido.

Maneja los siguientes casos de error HTTP:
- 500 → error: "registration API could not be reached"
- 404 → error: "business is not registered"

Agrega al response:

{
  "business_registration": {
    "name": "Example Company Pty",
    "address": "NSW 2001"
  }
}

Casos a cubrir con tests (mockea el servidor externo):
- 10000000000 → inválido (GST false)
- 10120000004 → válido
- 53004085616 → error 500
- 51824753556 → error 404

Commit: "Completed: 'PT3: External Validation'"

---

## Consideraciones generales

- Maneja inputs con y sin formato (espacios, guiones, etc.)
- Los tests deben cubrir casos happy path y error cases
- El código debe ser limpio, modular y fácil de extender a nuevos países
- No uses LLMs ni autocompletado durante el desarrollo
```
