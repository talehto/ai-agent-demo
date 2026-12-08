/**
 * REST API client (api-conventions.md) and the mapping of failures to the
 * English error messages of requirements.md 5.8.
 */
import type { Person, PersonInput, SearchCriteria } from './types'

const PERSONS_URL = '/api/v1/persons'

export const NETWORK_ERROR_MESSAGE = 'No network connection. Check your connection and try again.'
export const UNAVAILABLE_ERROR_MESSAGE = 'The service is currently unavailable. Please try again later.'
export const UNEXPECTED_ERROR_MESSAGE = 'An unexpected error occurred. Please try again.'

/** One entry of the `fields` list of an error response (api-conventions.md 5). */
export interface ApiFieldError {
  field: string
  value: unknown
  message: string
}

/**
 * A failed API call. `status` is the HTTP status, or null when no response was
 * received. `message` is the English message to show to the user.
 */
export class ApiError extends Error {
  readonly status: number | null
  readonly fields: ApiFieldError[]

  constructor(status: number | null, message: string, fields: ApiFieldError[] = []) {
    super(message)
    this.name = 'ApiError'
    this.status = status
    this.fields = fields
  }
}

// Statuses whose error body message is shown as is (requirements.md 5.8).
const STATUSES_WITH_BACKEND_MESSAGE = [400, 403, 404, 422]
const UNAVAILABLE_STATUSES = [502, 503, 504]

function isFieldError(value: unknown): value is ApiFieldError {
  if (typeof value !== 'object' || value === null) return false
  const item = value as Record<string, unknown>
  return typeof item.field === 'string' && typeof item.message === 'string'
}

/** Read `{"error": {"message", "fields"}}` from a response, or null if it is not one. */
async function readErrorBody(response: Response): Promise<{ message: string; fields: ApiFieldError[] } | null> {
  try {
    const body: unknown = await response.json()
    const error = (body as { error?: unknown } | null)?.error
    if (typeof error !== 'object' || error === null) return null
    const { message, fields } = error as { message?: unknown; fields?: unknown }
    if (typeof message !== 'string') return null
    return { message, fields: Array.isArray(fields) ? fields.filter(isFieldError) : [] }
  } catch {
    return null
  }
}

async function send(url: string, init?: RequestInit): Promise<Response> {
  let response: Response
  try {
    response = await fetch(url, init)
  } catch {
    // fetch fails only when no response was received.
    throw new ApiError(null, navigator.onLine === false ? NETWORK_ERROR_MESSAGE : UNAVAILABLE_ERROR_MESSAGE)
  }
  if (response.ok) return response

  if (UNAVAILABLE_STATUSES.includes(response.status)) {
    throw new ApiError(response.status, UNAVAILABLE_ERROR_MESSAGE)
  }
  if (STATUSES_WITH_BACKEND_MESSAGE.includes(response.status)) {
    const body = await readErrorBody(response)
    if (body) throw new ApiError(response.status, body.message, body.fields)
  }
  // HTTP 500 or any other unexpected response.
  throw new ApiError(response.status, UNEXPECTED_ERROR_MESSAGE)
}

async function readJson<T>(response: Response): Promise<T> {
  try {
    return (await response.json()) as T
  } catch {
    throw new ApiError(response.status, UNEXPECTED_ERROR_MESSAGE)
  }
}

function jsonRequest(method: string, body: unknown): RequestInit {
  return {
    method,
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  }
}

function personUrl(customerNumber: string): string {
  return `${PERSONS_URL}/${encodeURIComponent(customerNumber)}`
}

/** GET /api/v1/persons with the given (non-empty) criteria. */
export async function searchPersons(criteria: SearchCriteria): Promise<Person[]> {
  const params = new URLSearchParams()
  for (const [key, value] of Object.entries(criteria)) {
    if (value) params.append(key, value)
  }
  const response = await send(`${PERSONS_URL}?${params.toString()}`)
  const persons = await readJson<unknown>(response)
  if (!Array.isArray(persons)) throw new ApiError(response.status, UNEXPECTED_ERROR_MESSAGE)
  return persons as Person[]
}

/** POST /api/v1/persons. Returns the created person with its customer number. */
export async function createPerson(input: PersonInput): Promise<Person> {
  const response = await send(PERSONS_URL, jsonRequest('POST', input))
  return readJson<Person>(response)
}

/** PUT /api/v1/persons/{customer_number}. Replaces all editable fields. */
export async function updatePerson(customerNumber: string, input: PersonInput): Promise<Person> {
  const response = await send(personUrl(customerNumber), jsonRequest('PUT', input))
  return readJson<Person>(response)
}

/** DELETE /api/v1/persons/{customer_number}. */
export async function deletePerson(customerNumber: string): Promise<void> {
  await send(personUrl(customerNumber), { method: 'DELETE' })
}
