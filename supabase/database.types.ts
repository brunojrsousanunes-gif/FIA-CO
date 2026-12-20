export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.1"
  }
  public: {
    Tables: {
      business_registration_requests: {
        Row: {
          company_legal_name: string
          contact_name: string
          contact_phone: string | null
          country_code: string
          created_at: string
          id: string
          organization_id: string | null
          request_key: string
          requester_email: string
          requester_id: string
          review_note: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          tax_id_last4: string | null
          trade_name: string | null
          updated_at: string
          website: string | null
        }
        ComputedFields: never
        Insert: {
          company_legal_name: string
          contact_name: string
          contact_phone?: string | null
          country_code: string
          created_at?: string
          id?: string
          organization_id?: string | null
          request_key: string
          requester_email: string
          requester_id: string
          review_note?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          tax_id_last4?: string | null
          trade_name?: string | null
          updated_at?: string
          website?: string | null
        }
        Update: {
          company_legal_name?: string
          contact_name?: string
          contact_phone?: string | null
          country_code?: string
          created_at?: string
          id?: string
          organization_id?: string | null
          request_key?: string
          requester_email?: string
          requester_id?: string
          review_note?: string | null
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          tax_id_last4?: string | null
          trade_name?: string | null
          updated_at?: string
          website?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "business_registration_requests_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      inventory_items: {
        Row: {
          active: boolean
          created_at: string
          created_by: string
          description: string
          id: string
          organization_id: string
          sku: string
          unit: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          active?: boolean
          created_at?: string
          created_by: string
          description: string
          id?: string
          organization_id: string
          sku: string
          unit?: string
          updated_at?: string
        }
        Update: {
          active?: boolean
          created_at?: string
          created_by?: string
          description?: string
          id?: string
          organization_id?: string
          sku?: string
          unit?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "inventory_items_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      inventory_movements: {
        Row: {
          created_at: string
          created_by: string
          id: string
          item_id: string
          movement_type: string
          note: string
          operation_id: string | null
          organization_id: string
          quantity: number
          request_key: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by: string
          id?: string
          item_id: string
          movement_type: string
          note: string
          operation_id?: string | null
          organization_id: string
          quantity: number
          request_key: string
        }
        Update: {
          created_at?: string
          created_by?: string
          id?: string
          item_id?: string
          movement_type?: string
          note?: string
          operation_id?: string | null
          organization_id?: string
          quantity?: number
          request_key?: string
        }
        Relationships: [
          {
            foreignKeyName: "inventory_movements_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "inventory_items"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "inventory_movements_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "inventory_stock"
            referencedColumns: ["item_id"]
          },
          {
            foreignKeyName: "inventory_movements_item_id_organization_id_fkey"
            columns: ["item_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "inventory_items"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "inventory_movements_item_id_organization_id_fkey"
            columns: ["item_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "inventory_stock"
            referencedColumns: ["item_id", "organization_id"]
          },
          {
            foreignKeyName: "inventory_movements_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "inventory_movements_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      inventory_reservations: {
        Row: {
          created_at: string
          created_by: string
          id: string
          item_id: string
          operation_id: string
          organization_id: string
          quantity: number
          request_key: string
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by: string
          id?: string
          item_id: string
          operation_id: string
          organization_id: string
          quantity: number
          request_key: string
          status?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          created_by?: string
          id?: string
          item_id?: string
          operation_id?: string
          organization_id?: string
          quantity?: number
          request_key?: string
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "inventory_reservations_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "inventory_items"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "inventory_reservations_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "inventory_stock"
            referencedColumns: ["item_id"]
          },
          {
            foreignKeyName: "inventory_reservations_item_id_organization_id_fkey"
            columns: ["item_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "inventory_items"
            referencedColumns: ["id", "organization_id"]
          },
          {
            foreignKeyName: "inventory_reservations_item_id_organization_id_fkey"
            columns: ["item_id", "organization_id"]
            isOneToOne: false
            referencedRelation: "inventory_stock"
            referencedColumns: ["item_id", "organization_id"]
          },
          {
            foreignKeyName: "inventory_reservations_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "inventory_reservations_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      logistics_quotes: {
        Row: {
          amount_cents: number
          created_at: string
          created_by: string
          currency: string
          eta_days: number | null
          id: string
          label: string
          operation_id: string
          provider_organization_id: string
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          amount_cents: number
          created_at?: string
          created_by: string
          currency?: string
          eta_days?: number | null
          id?: string
          label: string
          operation_id: string
          provider_organization_id: string
          status?: string
          updated_at?: string
        }
        Update: {
          amount_cents?: number
          created_at?: string
          created_by?: string
          currency?: string
          eta_days?: number | null
          id?: string
          label?: string
          operation_id?: string
          provider_organization_id?: string
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "logistics_quotes_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "logistics_quotes_provider_organization_id_fkey"
            columns: ["provider_organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_audit_events: {
        Row: {
          actor_id: string
          created_at: string
          event_data: NonNullable<Json>
          event_hash: string
          event_type: string
          id: number
          operation_id: string
          previous_hash: string | null
          request_id: string
        }
        ComputedFields: never
        Insert: {
          actor_id: string
          created_at?: string
          event_data?: NonNullable<Json>
          event_hash: string
          event_type: string
          id?: never
          operation_id: string
          previous_hash?: string | null
          request_id?: string
        }
        Update: {
          actor_id?: string
          created_at?: string
          event_data?: NonNullable<Json>
          event_hash?: string
          event_type?: string
          id?: never
          operation_id?: string
          previous_hash?: string | null
          request_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_audit_events_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_confirmations: {
        Row: {
          confirmation_type: string
          confirmed_at: string
          confirmed_by: string
          id: string
          idempotency_key: string
          metadata: NonNullable<Json>
          operation_id: string
          participant_role: string
        }
        ComputedFields: never
        Insert: {
          confirmation_type: string
          confirmed_at?: string
          confirmed_by: string
          id?: string
          idempotency_key?: string
          metadata?: NonNullable<Json>
          operation_id: string
          participant_role: string
        }
        Update: {
          confirmation_type?: string
          confirmed_at?: string
          confirmed_by?: string
          id?: string
          idempotency_key?: string
          metadata?: NonNullable<Json>
          operation_id?: string
          participant_role?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_confirmations_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_cost_items: {
        Row: {
          amount_cents: number
          category: string
          created_at: string
          created_by: string
          currency: string
          id: string
          label: string
          operation_id: string
          organization_id: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          amount_cents: number
          category: string
          created_at?: string
          created_by: string
          currency?: string
          id?: string
          label: string
          operation_id: string
          organization_id: string
          updated_at?: string
        }
        Update: {
          amount_cents?: number
          category?: string
          created_at?: string
          created_by?: string
          currency?: string
          id?: string
          label?: string
          operation_id?: string
          organization_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_cost_items_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_cost_items_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_evidence: {
        Row: {
          created_at: string
          evidence_type: string
          id: string
          operation_id: string
          sha256_hex: string
          storage_path: string
          uploaded_by: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          evidence_type: string
          id?: string
          operation_id: string
          sha256_hex: string
          storage_path: string
          uploaded_by: string
        }
        Update: {
          created_at?: string
          evidence_type?: string
          id?: string
          operation_id?: string
          sha256_hex?: string
          storage_path?: string
          uploaded_by?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_evidence_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_financials: {
        Row: {
          amount_cents: number | null
          calculated_margin_cents: number | null
          margin_floor_cents: number
          margin_status: string
          operation_id: string
          organization_id: string
          total_cost_cents: number
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          amount_cents?: number | null
          calculated_margin_cents?: number | null
          margin_floor_cents?: number
          margin_status?: string
          operation_id: string
          organization_id: string
          total_cost_cents?: number
          updated_at?: string
        }
        Update: {
          amount_cents?: number | null
          calculated_margin_cents?: number | null
          margin_floor_cents?: number
          margin_status?: string
          operation_id?: string
          organization_id?: string
          total_cost_cents?: number
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_financials_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_financials_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_guest_events: {
        Row: {
          created_at: string
          event_data: NonNullable<Json>
          event_type: string
          id: number
          invitation_id: string
          operation_id: string
          participant_role: string
          request_key: string
          session_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          event_data?: NonNullable<Json>
          event_type: string
          id?: never
          invitation_id: string
          operation_id: string
          participant_role: string
          request_key: string
          session_id: string
        }
        Update: {
          created_at?: string
          event_data?: NonNullable<Json>
          event_type?: string
          id?: never
          invitation_id?: string
          operation_id?: string
          participant_role?: string
          request_key?: string
          session_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_guest_events_invitation_id_fkey"
            columns: ["invitation_id"]
            isOneToOne: false
            referencedRelation: "operation_guest_invitations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_guest_events_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_guest_events_session_id_fkey"
            columns: ["session_id"]
            isOneToOne: false
            referencedRelation: "operation_guest_sessions"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_guest_evidence: {
        Row: {
          byte_size: number
          cleanup_claimed_at: string | null
          created_at: string
          id: string
          invitation_id: string
          metadata_status: string
          mime_type: string
          object_path: string
          operation_id: string
          participant_role: string
          sanitized_object_path: string | null
          scan_status: string
          session_id: string
          sha256_hex: string
          upload_status: string
        }
        ComputedFields: never
        Insert: {
          byte_size: number
          cleanup_claimed_at?: string | null
          created_at?: string
          id?: string
          invitation_id: string
          metadata_status?: string
          mime_type: string
          object_path: string
          operation_id: string
          participant_role: string
          sanitized_object_path?: string | null
          scan_status?: string
          session_id: string
          sha256_hex: string
          upload_status?: string
        }
        Update: {
          byte_size?: number
          cleanup_claimed_at?: string | null
          created_at?: string
          id?: string
          invitation_id?: string
          metadata_status?: string
          mime_type?: string
          object_path?: string
          operation_id?: string
          participant_role?: string
          sanitized_object_path?: string | null
          scan_status?: string
          session_id?: string
          sha256_hex?: string
          upload_status?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_guest_evidence_invitation_id_fkey"
            columns: ["invitation_id"]
            isOneToOne: false
            referencedRelation: "operation_guest_invitations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_guest_evidence_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_guest_evidence_session_id_fkey"
            columns: ["session_id"]
            isOneToOne: false
            referencedRelation: "operation_guest_sessions"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_guest_invitations: {
        Row: {
          consumed_at: string | null
          created_at: string
          expires_at: string
          failed_attempts: number
          id: string
          invited_by: string
          max_attempts: number
          operation_id: string
          participant_role: string
          pin_hash: string
          revoked_at: string | null
          status: string
          token_hash: string
        }
        ComputedFields: never
        Insert: {
          consumed_at?: string | null
          created_at?: string
          expires_at: string
          failed_attempts?: number
          id?: string
          invited_by: string
          max_attempts?: number
          operation_id: string
          participant_role: string
          pin_hash: string
          revoked_at?: string | null
          status?: string
          token_hash: string
        }
        Update: {
          consumed_at?: string | null
          created_at?: string
          expires_at?: string
          failed_attempts?: number
          id?: string
          invited_by?: string
          max_attempts?: number
          operation_id?: string
          participant_role?: string
          pin_hash?: string
          revoked_at?: string | null
          status?: string
          token_hash?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_guest_invitations_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_guest_sessions: {
        Row: {
          created_at: string
          expires_at: string
          id: string
          invitation_id: string
          last_seen_at: string
          operation_id: string
          participant_role: string
          resume_count: number
          revoked_at: string | null
          session_token_hash: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          expires_at: string
          id?: string
          invitation_id: string
          last_seen_at?: string
          operation_id: string
          participant_role: string
          resume_count?: number
          revoked_at?: string | null
          session_token_hash: string
        }
        Update: {
          created_at?: string
          expires_at?: string
          id?: string
          invitation_id?: string
          last_seen_at?: string
          operation_id?: string
          participant_role?: string
          resume_count?: number
          revoked_at?: string | null
          session_token_hash?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_guest_sessions_invitation_id_fkey"
            columns: ["invitation_id"]
            isOneToOne: false
            referencedRelation: "operation_guest_invitations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_guest_sessions_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_incidents: {
        Row: {
          blocks_progress: boolean
          created_at: string
          description: string
          id: string
          incident_type: string
          opened_by: string
          operation_id: string
          resolution_note: string | null
          resolved_at: string | null
          resolved_by: string | null
          status: string
        }
        ComputedFields: never
        Insert: {
          blocks_progress?: boolean
          created_at?: string
          description: string
          id?: string
          incident_type: string
          opened_by: string
          operation_id: string
          resolution_note?: string | null
          resolved_at?: string | null
          resolved_by?: string | null
          status?: string
        }
        Update: {
          blocks_progress?: boolean
          created_at?: string
          description?: string
          id?: string
          incident_type?: string
          opened_by?: string
          operation_id?: string
          resolution_note?: string | null
          resolved_at?: string | null
          resolved_by?: string | null
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_incidents_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_notifications: {
        Row: {
          created_at: string
          event_type: string
          id: number
          message: string
          operation_id: string
          read_at: string | null
          recipient_organization_id: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          event_type: string
          id?: never
          message: string
          operation_id: string
          read_at?: string | null
          recipient_organization_id?: string | null
        }
        Update: {
          created_at?: string
          event_type?: string
          id?: never
          message?: string
          operation_id?: string
          read_at?: string | null
          recipient_organization_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "operation_notifications_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_notifications_recipient_organization_id_fkey"
            columns: ["recipient_organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_participants: {
        Row: {
          accepted_at: string | null
          accepted_by: string | null
          created_at: string
          id: string
          invited_by: string
          operation_id: string
          organization_id: string
          participant_role: string
          responsibility: string
          status: string
        }
        ComputedFields: never
        Insert: {
          accepted_at?: string | null
          accepted_by?: string | null
          created_at?: string
          id?: string
          invited_by: string
          operation_id: string
          organization_id: string
          participant_role: string
          responsibility?: string
          status?: string
        }
        Update: {
          accepted_at?: string | null
          accepted_by?: string | null
          created_at?: string
          id?: string
          invited_by?: string
          operation_id?: string
          organization_id?: string
          participant_role?: string
          responsibility?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "operation_participants_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operation_participants_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      operations: {
        Row: {
          amount_cents: number | null
          calculated_margin_cents: number | null
          counterparty_organization_id: string | null
          counterparty_role: string | null
          created_at: string
          created_by: string
          currency: string
          destination_label: string | null
          id: string
          initiator_role: string | null
          is_synthetic: boolean
          item_description: string | null
          location_label: string | null
          margin_floor_cents: number
          margin_status: string
          operation_type: string
          origin_label: string | null
          owner_organization_id: string | null
          parent_operation_id: string | null
          quantity: number | null
          quantity_unit: string | null
          reference: string
          status: string
          status_before_block: string | null
          title: string
          updated_at: string
          version: number
        }
        ComputedFields: never
        Insert: {
          amount_cents?: number | null
          calculated_margin_cents?: number | null
          counterparty_organization_id?: string | null
          counterparty_role?: string | null
          created_at?: string
          created_by: string
          currency?: string
          destination_label?: string | null
          id?: string
          initiator_role?: string | null
          is_synthetic?: boolean
          item_description?: string | null
          location_label?: string | null
          margin_floor_cents?: number
          margin_status?: string
          operation_type?: string
          origin_label?: string | null
          owner_organization_id?: string | null
          parent_operation_id?: string | null
          quantity?: number | null
          quantity_unit?: string | null
          reference: string
          status?: string
          status_before_block?: string | null
          title: string
          updated_at?: string
          version?: number
        }
        Update: {
          amount_cents?: number | null
          calculated_margin_cents?: number | null
          counterparty_organization_id?: string | null
          counterparty_role?: string | null
          created_at?: string
          created_by?: string
          currency?: string
          destination_label?: string | null
          id?: string
          initiator_role?: string | null
          is_synthetic?: boolean
          item_description?: string | null
          location_label?: string | null
          margin_floor_cents?: number
          margin_status?: string
          operation_type?: string
          origin_label?: string | null
          owner_organization_id?: string | null
          parent_operation_id?: string | null
          quantity?: number | null
          quantity_unit?: string | null
          reference?: string
          status?: string
          status_before_block?: string | null
          title?: string
          updated_at?: string
          version?: number
        }
        Relationships: [
          {
            foreignKeyName: "operations_counterparty_organization_id_fkey"
            columns: ["counterparty_organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operations_owner_organization_id_fkey"
            columns: ["owner_organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "operations_parent_operation_id_fkey"
            columns: ["parent_operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
      organization_members: {
        Row: {
          created_at: string
          member_role: string
          organization_id: string
          status: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          member_role?: string
          organization_id: string
          status?: string
          user_id: string
        }
        Update: {
          created_at?: string
          member_role?: string
          organization_id?: string
          status?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "organization_members_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      organization_provider_qualifications: {
        Row: {
          capability: string
          created_at: string
          evidence_ref: string | null
          expires_at: string | null
          organization_id: string
          qualification_status: string
          updated_at: string
          verified_at: string | null
          verified_by: string | null
        }
        ComputedFields: never
        Insert: {
          capability: string
          created_at?: string
          evidence_ref?: string | null
          expires_at?: string | null
          organization_id: string
          qualification_status?: string
          updated_at?: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Update: {
          capability?: string
          created_at?: string
          evidence_ref?: string | null
          expires_at?: string | null
          organization_id?: string
          qualification_status?: string
          updated_at?: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "organization_provider_qualifications_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      organization_verifications: {
        Row: {
          created_at: string
          evidence_ref: string | null
          expires_at: string | null
          legal_name: string | null
          organization_id: string
          tax_id_last4: string | null
          updated_at: string
          verification_method: string | null
          verification_status: string
          verified_at: string | null
          verified_by: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          evidence_ref?: string | null
          expires_at?: string | null
          legal_name?: string | null
          organization_id: string
          tax_id_last4?: string | null
          updated_at?: string
          verification_method?: string | null
          verification_status?: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Update: {
          created_at?: string
          evidence_ref?: string | null
          expires_at?: string | null
          legal_name?: string | null
          organization_id?: string
          tax_id_last4?: string | null
          updated_at?: string
          verification_method?: string | null
          verification_status?: string
          verified_at?: string | null
          verified_by?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "organization_verifications_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: true
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      organizations: {
        Row: {
          created_at: string
          demo_code: string | null
          id: string
          is_synthetic: boolean
          name: string
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          demo_code?: string | null
          id?: string
          is_synthetic?: boolean
          name: string
          status?: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          demo_code?: string | null
          id?: string
          is_synthetic?: boolean
          name?: string
          status?: string
          updated_at?: string
        }
        Relationships: []
      }
      pilot_access_requests: {
        Row: {
          approval_source: string | null
          created_at: string
          id: string
          organization_id: string
          requested_member_role: string
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          approval_source?: string | null
          created_at?: string
          id?: string
          organization_id: string
          requested_member_role?: string
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          updated_at?: string
          user_id: string
        }
        Update: {
          approval_source?: string | null
          created_at?: string
          id?: string
          organization_id?: string
          requested_member_role?: string
          reviewed_at?: string | null
          reviewed_by?: string | null
          status?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "pilot_access_requests_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      profiles: {
        Row: {
          created_at: string
          display_name: string
          platform_role: string
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          display_name: string
          platform_role?: string
          updated_at?: string
          user_id: string
        }
        Update: {
          created_at?: string
          display_name?: string
          platform_role?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: []
      }
    }
    Views: {
      inventory_stock: {
        Row: {
          active: boolean | null
          available: number | null
          description: string | null
          item_id: string | null
          on_hand: number | null
          organization_id: string | null
          reserved: number | null
          sku: string | null
          unit: string | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "inventory_items_organization_id_fkey"
            columns: ["organization_id"]
            isOneToOne: false
            referencedRelation: "organizations"
            referencedColumns: ["id"]
          },
        ]
      }
      operation_audit_timeline: {
        Row: {
          created_at: string | null
          event_type: string | null
          id: number | null
          operation_id: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string | null
          event_type?: string | null
          id?: number | null
          operation_id?: string | null
        }
        Update: {
          created_at?: string | null
          event_type?: string | null
          id?: number | null
          operation_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "operation_audit_events_operation_id_fkey"
            columns: ["operation_id"]
            isOneToOne: false
            referencedRelation: "operations"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Functions: {
      accept_operation_invitation: {
        Args: {
          request_key: string
          target_operation: string
          target_role: string
        }
        Returns: {
          accepted_at: string | null
          accepted_by: string | null
          created_at: string
          id: string
          invited_by: string
          operation_id: string
          organization_id: string
          participant_role: string
          responsibility: string
          status: string
        }
        SetofOptions: {
          from: "*"
          to: "operation_participants"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      authorize_organization_admin: {
        Args: {
          decision: string
          target_organization: string
          target_request_key: string
          target_user: string
        }
        Returns: string
      }
      authorize_organization_l3: {
        Args: {
          authorization_valid_until?: string
          request_key: string
          target_organization: string
        }
        Returns: string
      }
      authorize_organization_l3_authority: {
        Args: {
          authority_valid_until: string
          decision: string
          evidence_ref: string
          target_authority_type: string
          target_organization: string
          target_request_key: string
          target_user: string
        }
        Returns: string
      }
      authorize_platform_admin: {
        Args: {
          decision: string
          target_request_key: string
          target_user: string
        }
        Returns: string
      }
      authorize_platform_team_role: {
        Args: {
          decision: string
          reason: string
          target_request_key: string
          target_role: string
          target_user: string
        }
        Returns: string
      }
      claim_expired_operation_guest_evidence_uploads: {
        Args: { target_limit?: number; target_session_hash: string }
        Returns: {
          evidence_id: string
          object_path: string
        }[]
      }
      complete_operation_guest_evidence_upload: {
        Args: { target_evidence_id: string; target_session_hash: string }
        Returns: boolean
      }
      create_buyer_seller_operation_draft: {
        Args: {
          request_key: string
          target_confirm_start: boolean
          target_counterparty_organization: string
          target_item_description: string
          target_location_label: string
          target_owner_organization: string
          target_owner_role: string
          target_quantity: number
          target_quantity_unit: string
        }
        Returns: string
      }
      create_operation_draft: {
        Args: {
          request_key: string
          target_buyer_organization: string
          target_carrier_organization: string
          target_operation_type: string
          target_owner_organization: string
          target_seller_organization: string
          target_title: string
        }
        Returns: string
      }
      create_solo_first_operation_draft: {
        Args: {
          request_key: string
          target_operation_type: string
          target_owner_organization: string
          target_owner_role: string
          target_title: string
        }
        Returns: string
      }
      create_synthetic_operation_draft: {
        Args: {
          request_key: string
          target_buyer_organization: string
          target_carrier_organization: string
          target_operation_type: string
          target_owner_organization: string
          target_seller_organization: string
          target_title: string
        }
        Returns: string
      }
      create_synthetic_part_recovery: {
        Args: {
          carrier_demo_code: string
          part_description: string
          request_key: string
          sender_demo_code: string
          target_parent: string
        }
        Returns: {
          amount_cents: number | null
          calculated_margin_cents: number | null
          counterparty_organization_id: string | null
          counterparty_role: string | null
          created_at: string
          created_by: string
          currency: string
          destination_label: string | null
          id: string
          initiator_role: string | null
          is_synthetic: boolean
          item_description: string | null
          location_label: string | null
          margin_floor_cents: number
          margin_status: string
          operation_type: string
          origin_label: string | null
          owner_organization_id: string | null
          parent_operation_id: string | null
          quantity: number | null
          quantity_unit: string | null
          reference: string
          status: string
          status_before_block: string | null
          title: string
          updated_at: string
          version: number
        }
        SetofOptions: {
          from: "*"
          to: "operations"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      delete_logistics_quote: {
        Args: { request_key: string; target_quote: string }
        Returns: boolean
      }
      finish_expired_operation_guest_evidence_cleanup: {
        Args: { target_evidence_id: string; target_object_path: string }
        Returns: boolean
      }
      has_solo_first_operation_authority: {
        Args: { target_organization: string }
        Returns: boolean
      }
      is_guest_invitation_authority_current: {
        Args: { target_invitation: string }
        Returns: boolean
      }
      list_organization_authority_candidates: {
        Args: Record<PropertyKey, never>
        Returns: {
          display_name: string
          member_role: string
          organization_id: string
          organization_name: string
          user_email: string
          user_id: string
        }[]
      }
      list_pending_business_registration_requests: {
        Args: Record<PropertyKey, never>
        Returns: {
          company_legal_name: string
          contact_name: string
          contact_phone: string | null
          country_code: string
          created_at: string
          id: string
          organization_id: string | null
          request_key: string
          requester_email: string
          requester_id: string
          review_note: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          tax_id_last4: string | null
          trade_name: string | null
          updated_at: string
          website: string | null
        }[]
        SetofOptions: {
          from: "*"
          to: "business_registration_requests"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      list_platform_operations_overview: {
        Args: Record<PropertyKey, never>
        Returns: {
          blocking_incident_count: number
          buyer_receipt_confirmed_at: string
          delivery_confirmed_at: string
          open_incident_count: number
          operation_id: string
          operation_type: string
          participants: Json
          reference: string
          resolved_incident_count: number
          status: string
          title: string
          updated_at: string
        }[]
      }
      list_platform_team_candidates: {
        Args: Record<PropertyKey, never>
        Returns: {
          appointed_at: string
          display_name: string
          membership_status: string
          role_name: string
          user_email: string
          user_id: string
        }[]
      }
      mark_operation_notification_read: {
        Args: { target_notification: number }
        Returns: {
          created_at: string
          event_type: string
          id: number
          message: string
          operation_id: string
          read_at: string | null
          recipient_organization_id: string | null
        }
        SetofOptions: {
          from: "*"
          to: "operation_notifications"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      read_operation_guest_view: {
        Args: { target_session_hash: string }
        Returns: Json
      }
      record_inventory_movement: {
        Args: {
          amount: number
          explanation: string
          linked_operation?: string
          movement: string
          p_request_key: string
          target_item: string
        }
        Returns: {
          created_at: string
          created_by: string
          id: string
          item_id: string
          movement_type: string
          note: string
          operation_id: string | null
          organization_id: string
          quantity: number
          request_key: string
        }
        SetofOptions: {
          from: "*"
          to: "inventory_movements"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      record_operation_guest_event: {
        Args: {
          target_event_data: Json
          target_event_type: string
          target_request_key: string
          target_session_hash: string
        }
        Returns: Json
      }
      redeem_operation_guest_invitation: {
        Args: {
          target_pin_hash: string
          target_session_hash: string
          target_session_ttl_seconds?: number
          target_token_hash: string
        }
        Returns: Json
      }
      release_inventory_reservation: {
        Args: { final_status: string; target_reservation: string }
        Returns: {
          created_at: string
          created_by: string
          id: string
          item_id: string
          operation_id: string
          organization_id: string
          quantity: number
          request_key: string
          status: string
          updated_at: string
        }
        SetofOptions: {
          from: "*"
          to: "inventory_reservations"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      release_operation_guest_evidence_upload: {
        Args: { target_evidence_id: string; target_session_hash: string }
        Returns: boolean
      }
      request_business_registration: {
        Args: {
          target_contact_name: string
          target_contact_phone: string
          target_country_code: string
          target_legal_name: string
          target_request_key: string
          target_tax_id_last4: string
          target_trade_name: string
          target_website: string
        }
        Returns: {
          company_legal_name: string
          contact_name: string
          contact_phone: string | null
          country_code: string
          created_at: string
          id: string
          organization_id: string | null
          request_key: string
          requester_email: string
          requester_id: string
          review_note: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          tax_id_last4: string | null
          trade_name: string | null
          updated_at: string
          website: string | null
        }
        SetofOptions: {
          from: "*"
          to: "business_registration_requests"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      request_pilot_access: {
        Args: { target_demo_code: string; target_display_name: string }
        Returns: {
          approval_source: string | null
          created_at: string
          id: string
          organization_id: string
          requested_member_role: string
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          updated_at: string
          user_id: string
        }
        SetofOptions: {
          from: "*"
          to: "pilot_access_requests"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      reserve_inventory_item: {
        Args: {
          amount: number
          p_request_key: string
          target_item: string
          target_operation: string
        }
        Returns: {
          created_at: string
          created_by: string
          id: string
          item_id: string
          operation_id: string
          organization_id: string
          quantity: number
          request_key: string
          status: string
          updated_at: string
        }
        SetofOptions: {
          from: "*"
          to: "inventory_reservations"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      reserve_operation_guest_evidence_upload: {
        Args: {
          target_byte_size: number
          target_evidence_id: string
          target_mime_type: string
          target_session_hash: string
          target_sha256_hex: string
        }
        Returns: Json
      }
      resume_operation_guest_invitation: {
        Args: {
          target_pin_hash: string
          target_session_hash: string
          target_session_ttl_seconds?: number
          target_token_hash: string
        }
        Returns: Json
      }
      review_business_registration: {
        Args: {
          decision: string
          review_note: string
          target_request: string
          target_request_key: string
        }
        Returns: {
          company_legal_name: string
          contact_name: string
          contact_phone: string | null
          country_code: string
          created_at: string
          id: string
          organization_id: string | null
          request_key: string
          requester_email: string
          requester_id: string
          review_note: string | null
          reviewed_at: string | null
          reviewed_by: string | null
          status: string
          tax_id_last4: string | null
          trade_name: string | null
          updated_at: string
          website: string | null
        }
        SetofOptions: {
          from: "*"
          to: "business_registration_requests"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      revoke_operation_guest_invitation: {
        Args: { target_invitation: string }
        Returns: boolean
      }
      revoke_organization_l3_authorization: {
        Args: { request_key: string; target_organization: string }
        Returns: string
      }
      search_operation_partner_organizations: {
        Args: {
          target_limit?: number
          target_owner_organization: string
          target_query: string
        }
        Returns: {
          organization_id: string
          organization_name: string
        }[]
      }
      select_logistics_quote: {
        Args: { request_key: string; target_quote: string }
        Returns: {
          amount_cents: number
          created_at: string
          created_by: string
          currency: string
          eta_days: number | null
          id: string
          label: string
          operation_id: string
          provider_organization_id: string
          status: string
          updated_at: string
        }
        SetofOptions: {
          from: "*"
          to: "logistics_quotes"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      transition_operation: {
        Args: {
          expected_version: number
          request_key: string
          target_operation: string
          target_status: string
        }
        Returns: {
          amount_cents: number | null
          calculated_margin_cents: number | null
          counterparty_organization_id: string | null
          counterparty_role: string | null
          created_at: string
          created_by: string
          currency: string
          destination_label: string | null
          id: string
          initiator_role: string | null
          is_synthetic: boolean
          item_description: string | null
          location_label: string | null
          margin_floor_cents: number
          margin_status: string
          operation_type: string
          origin_label: string | null
          owner_organization_id: string | null
          parent_operation_id: string | null
          quantity: number | null
          quantity_unit: string | null
          reference: string
          status: string
          status_before_block: string | null
          title: string
          updated_at: string
          version: number
        }
        SetofOptions: {
          from: "*"
          to: "operations"
          isOneToOne: true
          isSetofReturn: false
        }
      }
    }
    Enums: {
      [_ in never]: never
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {},
  },
} as const
