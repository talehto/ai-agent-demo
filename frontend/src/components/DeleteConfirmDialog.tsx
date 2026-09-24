import { useState, type ReactNode } from 'react'
import type { Person } from '../types'

interface DeleteConfirmDialogProps {
  person: Person
  onConfirm: () => Promise<void>
  onCancel: () => void
  /** Global messages, shown above the dialog so that they do not cover it. */
  messages: ReactNode
}

/** The application's own confirmation dialog (requirements.md 5.6), not window.confirm. */
export function DeleteConfirmDialog({ person, onConfirm, onCancel, messages }: DeleteConfirmDialogProps) {
  const [deleting, setDeleting] = useState(false)

  async function handleConfirm() {
    setDeleting(true)
    try {
      await onConfirm()
    } finally {
      setDeleting(false)
    }
  }

  return (
    <div className="modal-backdrop">
      {messages}
      <div
        id="delete-confirm-dialog"
        className="modal"
        role="alertdialog"
        aria-modal="true"
        aria-labelledby="delete-confirm-text"
      >
        <p id="delete-confirm-text">
          Haluatko varmasti poistaa? {person.first_name} {person.last_name}, asiakasnumero {person.customer_number}
        </p>
        <div className="buttons">
          <button id="delete-confirm-button" type="button" className="danger" disabled={deleting} onClick={handleConfirm}>
            Poista
          </button>
          <button id="delete-cancel-button" type="button" onClick={onCancel}>
            Peruuta
          </button>
        </div>
      </div>
    </div>
  )
}
