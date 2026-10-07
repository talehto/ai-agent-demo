import type { ApiFieldError } from '../api'

/** A global error: an English message and, for an unexpected HTTP 422, the invalid fields. */
export interface GlobalError {
  message: string
  fields: ApiFieldError[]
}

/** A success or info message in Finnish. */
export type InfoMessage = { kind: 'text'; text: string } | { kind: 'created'; customerNumber: string }

interface MessagesProps {
  error: GlobalError | null
  info: InfoMessage | null
  onCloseError: () => void
}

function formatValue(value: unknown): string {
  return value === null || value === undefined ? 'null' : JSON.stringify(value)
}

export function Messages({ error, info, onCloseError }: MessagesProps) {
  if (!error && !info) return null

  return (
    <div className="messages">
      {error && (
        <div className="message message-error" role="alert">
          <div id="error-message">
            <span>{error.message}</span>
            {error.fields.length > 0 && (
              <ul>
                {error.fields.map((field, index) => (
                  <li key={index}>
                    {field.field} ({formatValue(field.value)}): {field.message}
                  </li>
                ))}
              </ul>
            )}
          </div>
          <button id="error-message-close" type="button" aria-label="Sulje virheilmoitus" onClick={onCloseError}>
            ×
          </button>
        </div>
      )}
      {info && (
        <div className="message message-info" role="status">
          <div id="info-message">
            {info.kind === 'created' ? (
              <>
                Henkilö lisätty. Asiakasnumero: <span id="created-customer-number">{info.customerNumber}</span>
              </>
            ) : (
              info.text
            )}
          </div>
        </div>
      )}
    </div>
  )
}
