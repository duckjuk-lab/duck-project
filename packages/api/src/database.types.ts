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
      admin_audit: {
        Row: {
          action: string
          admin_id: string
          after: Json | null
          before: Json | null
          created_at: string
          id: number
          reason: string | null
          service: string | null
          target_id: string | null
          target_table: string | null
        }
        ComputedFields: never
        Insert: {
          action: string
          admin_id: string
          after?: Json | null
          before?: Json | null
          created_at?: string
          id?: never
          reason?: string | null
          service?: string | null
          target_id?: string | null
          target_table?: string | null
        }
        Update: {
          action?: string
          admin_id?: string
          after?: Json | null
          before?: Json | null
          created_at?: string
          id?: never
          reason?: string | null
          service?: string | null
          target_id?: string | null
          target_table?: string | null
        }
        Relationships: []
      }
      admin_members: {
        Row: {
          created_at: string
          email: string
          role: string
          services: string[]
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          email: string
          role: string
          services?: string[]
          user_id: string
        }
        Update: {
          created_at?: string
          email?: string
          role?: string
          services?: string[]
          user_id?: string
        }
        Relationships: []
      }
      attendance_status: {
        Row: {
          last_day: string | null
          last_protected_on: string | null
          month_days: number
          streak: number
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          last_day?: string | null
          last_protected_on?: string | null
          month_days?: number
          streak?: number
          updated_at?: string
          user_id: string
        }
        Update: {
          last_day?: string | null
          last_protected_on?: string | null
          month_days?: number
          streak?: number
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "attendance_status_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: true
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      auth_links: {
        Row: {
          created_at: string
          id: number
          provider: string
          subject: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: never
          provider: string
          subject: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: never
          provider?: string
          subject?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "auth_links_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      consents: {
        Row: {
          agreed: boolean
          consent_type: string
          created_at: string
          id: number
          user_id: string
          version: string
        }
        ComputedFields: never
        Insert: {
          agreed: boolean
          consent_type: string
          created_at?: string
          id?: never
          user_id: string
          version: string
        }
        Update: {
          agreed?: boolean
          consent_type?: string
          created_at?: string
          id?: never
          user_id?: string
          version?: string
        }
        Relationships: [
          {
            foreignKeyName: "consents_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      decor_inventory: {
        Row: {
          box_opened_on: string | null
          box_streak: number
          equipped: string[]
          monthly_gift_month: string | null
          owned: string[]
          pieces: number
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          box_opened_on?: string | null
          box_streak?: number
          equipped?: string[]
          monthly_gift_month?: string | null
          owned?: string[]
          pieces?: number
          updated_at?: string
          user_id: string
        }
        Update: {
          box_opened_on?: string | null
          box_streak?: number
          equipped?: string[]
          monthly_gift_month?: string | null
          owned?: string[]
          pieces?: number
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "decor_inventory_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: true
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      decor_items: {
        Row: {
          id: string
          price: number
          slot: string
          sort_order: number
        }
        ComputedFields: never
        Insert: {
          id: string
          price: number
          slot: string
          sort_order: number
        }
        Update: {
          id?: string
          price?: number
          slot?: string
          sort_order?: number
        }
        Relationships: []
      }
      duck_profiles: {
        Row: {
          equipped_items: NonNullable<Json>
          exp: number
          food: number
          level: number
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          equipped_items?: NonNullable<Json>
          exp?: number
          food?: number
          level?: number
          updated_at?: string
          user_id: string
        }
        Update: {
          equipped_items?: NonNullable<Json>
          exp?: number
          food?: number
          level?: number
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "duck_profiles_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: true
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      feature_flags: {
        Row: {
          channel: string
          enabled: boolean
          key: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          channel?: string
          enabled: boolean
          key: string
          updated_at?: string
        }
        Update: {
          channel?: string
          enabled?: boolean
          key?: string
          updated_at?: string
        }
        Relationships: []
      }
      feature_waitlist: {
        Row: {
          created_at: string
          feature: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          feature: string
          user_id: string
        }
        Update: {
          created_at?: string
          feature?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "feature_waitlist_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      game_pets: {
        Row: {
          adopted_at: string
          last_fed_at: string | null
          species: string
          total_fed: number
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          adopted_at?: string
          last_fed_at?: string | null
          species?: string
          total_fed?: number
          updated_at?: string
          user_id: string
        }
        Update: {
          adopted_at?: string
          last_fed_at?: string | null
          species?: string
          total_fed?: number
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "game_pets_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: true
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      inbox_items: {
        Row: {
          body: string
          created_at: string
          id: number
          kind: string
          route: string | null
          title: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          body: string
          created_at?: string
          id?: never
          kind: string
          route?: string | null
          title: string
          user_id: string
        }
        Update: {
          body?: string
          created_at?: string
          id?: never
          kind?: string
          route?: string | null
          title?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "inbox_items_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      mission_claims: {
        Row: {
          created_at: string
          id: number
          ledger_id: number | null
          mission_id: string
          period_key: string
          reward_snapshot: NonNullable<Json>
          status: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: never
          ledger_id?: number | null
          mission_id: string
          period_key: string
          reward_snapshot: NonNullable<Json>
          status?: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: never
          ledger_id?: number | null
          mission_id?: string
          period_key?: string
          reward_snapshot?: NonNullable<Json>
          status?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "mission_claims_ledger_id_fkey"
            columns: ["ledger_id"]
            isOneToOne: false
            referencedRelation: "wallet_ledger"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mission_claims_mission_id_fkey"
            columns: ["mission_id"]
            isOneToOne: false
            referencedRelation: "missions"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "mission_claims_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      missions: {
        Row: {
          client_claimable: boolean
          created_at: string
          enabled: boolean
          id: string
          period: string
          reward_amount: number
          reward_currency: Database["public"]["Enums"]["currency"]
          title: string
        }
        ComputedFields: never
        Insert: {
          client_claimable?: boolean
          created_at?: string
          enabled?: boolean
          id: string
          period: string
          reward_amount: number
          reward_currency: Database["public"]["Enums"]["currency"]
          title: string
        }
        Update: {
          client_claimable?: boolean
          created_at?: string
          enabled?: boolean
          id?: string
          period?: string
          reward_amount?: number
          reward_currency?: Database["public"]["Enums"]["currency"]
          title?: string
        }
        Relationships: []
      }
      notices: {
        Row: {
          body: string
          created_at: string
          id: number
          kind: string
          published_at: string
          title: string
        }
        ComputedFields: never
        Insert: {
          body: string
          created_at?: string
          id?: never
          kind: string
          published_at?: string
          title: string
        }
        Update: {
          body?: string
          created_at?: string
          id?: never
          kind?: string
          published_at?: string
          title?: string
        }
        Relationships: []
      }
      pet_affection: {
        Row: {
          played_on: string | null
          plays_today: number
          points: number
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          played_on?: string | null
          plays_today?: number
          points?: number
          updated_at?: string
          user_id: string
        }
        Update: {
          played_on?: string | null
          plays_today?: number
          points?: number
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "pet_affection_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: true
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      pet_dex: {
        Row: {
          adopted_at: string
          affection_title: string
          graduated_at: string
          id: string
          species: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          adopted_at: string
          affection_title?: string
          graduated_at?: string
          id?: string
          species: string
          user_id: string
        }
        Update: {
          adopted_at?: string
          affection_title?: string
          graduated_at?: string
          id?: string
          species?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "pet_dex_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      pets: {
        Row: {
          birth_date: string | null
          breed: string | null
          created_at: string
          id: string
          image_key: string | null
          name: string
          species: string
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          birth_date?: string | null
          breed?: string | null
          created_at?: string
          id?: string
          image_key?: string | null
          name: string
          species: string
          updated_at?: string
          user_id: string
        }
        Update: {
          birth_date?: string | null
          breed?: string | null
          created_at?: string
          id?: string
          image_key?: string | null
          name?: string
          species?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "pets_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      provider_events: {
        Row: {
          event_id: string
          id: number
          payload_hash: string
          processed_at: string | null
          provider: string
          received_at: string
          status: string
        }
        ComputedFields: never
        Insert: {
          event_id: string
          id?: never
          payload_hash: string
          processed_at?: string | null
          provider: string
          received_at?: string
          status?: string
        }
        Update: {
          event_id?: string
          id?: never
          payload_hash?: string
          processed_at?: string | null
          provider?: string
          received_at?: string
          status?: string
        }
        Relationships: []
      }
      quiz_answers: {
        Row: {
          attempts: number
          correct: boolean
          day: string
          kind: string
          quiz_id: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          attempts?: number
          correct?: boolean
          day: string
          kind: string
          quiz_id: string
          user_id: string
        }
        Update: {
          attempts?: number
          correct?: boolean
          day?: string
          kind?: string
          quiz_id?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "quiz_answers_quiz_id_fkey"
            columns: ["quiz_id"]
            isOneToOne: false
            referencedRelation: "quizzes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "quiz_answers_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      quiz_series_progress: {
        Row: {
          last_answered_on: string | null
          results: boolean[]
          series_id: string
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          last_answered_on?: string | null
          results?: boolean[]
          series_id: string
          updated_at?: string
          user_id: string
        }
        Update: {
          last_answered_on?: string | null
          results?: boolean[]
          series_id?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "quiz_series_progress_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      quizzes: {
        Row: {
          answer_index: number
          category: string
          created_at: string
          explanation: string
          health: boolean
          id: string
          kind: string
          options: string[]
          question: string
          show_on: string
          source: string | null
        }
        ComputedFields: never
        Insert: {
          answer_index: number
          category: string
          created_at?: string
          explanation: string
          health?: boolean
          id?: string
          kind: string
          options: string[]
          question: string
          show_on: string
          source?: string | null
        }
        Update: {
          answer_index?: number
          category?: string
          created_at?: string
          explanation?: string
          health?: boolean
          id?: string
          kind?: string
          options?: string[]
          question?: string
          show_on?: string
          source?: string | null
        }
        Relationships: []
      }
      redemptions: {
        Row: {
          cost: number
          created_at: string
          id: string
          idempotency_key: string
          product_id: string
          provider_ref: string | null
          status: string
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          cost: number
          created_at?: string
          id?: string
          idempotency_key: string
          product_id: string
          provider_ref?: string | null
          status?: string
          updated_at?: string
          user_id: string
        }
        Update: {
          cost?: number
          created_at?: string
          id?: string
          idempotency_key?: string
          product_id?: string
          provider_ref?: string | null
          status?: string
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "redemptions_product_id_fkey"
            columns: ["product_id"]
            isOneToOne: false
            referencedRelation: "reward_products"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "redemptions_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      reward_products: {
        Row: {
          app_id: string | null
          category: string
          created_at: string
          enabled: boolean
          id: string
          name: string
          point_cost: number
          provider: string | null
          provider_product_ref: string | null
          stock: number | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          app_id?: string | null
          category: string
          created_at?: string
          enabled?: boolean
          id?: string
          name: string
          point_cost: number
          provider?: string | null
          provider_product_ref?: string | null
          stock?: number | null
          updated_at?: string
        }
        Update: {
          app_id?: string | null
          category?: string
          created_at?: string
          enabled?: boolean
          id?: string
          name?: string
          point_cost?: number
          provider?: string | null
          provider_product_ref?: string | null
          stock?: number | null
          updated_at?: string
        }
        Relationships: []
      }
      roulette_odds_schedule: {
        Row: {
          created_at: string
          effective_from: string
          id: number
          odds: NonNullable<Json>
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          effective_from: string
          id?: never
          odds: NonNullable<Json>
        }
        Update: {
          created_at?: string
          effective_from?: string
          id?: never
          odds?: NonNullable<Json>
        }
        Relationships: []
      }
      support_inquiries: {
        Row: {
          answer: string | null
          answered_at: string | null
          body: string
          created_at: string
          id: number
          kind: string
          status: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          answer?: string | null
          answered_at?: string | null
          body: string
          created_at?: string
          id?: never
          kind: string
          status?: string
          user_id: string
        }
        Update: {
          answer?: string | null
          answered_at?: string | null
          body?: string
          created_at?: string
          id?: never
          kind?: string
          status?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "support_inquiries_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      users: {
        Row: {
          birth_year: number | null
          created_at: string
          id: string
          real_pet_kind: string | null
          real_pet_name: string | null
          status: string
          updated_at: string
          withdrawn_at: string | null
        }
        ComputedFields: never
        Insert: {
          birth_year?: number | null
          created_at?: string
          id?: string
          real_pet_kind?: string | null
          real_pet_name?: string | null
          status?: string
          updated_at?: string
          withdrawn_at?: string | null
        }
        Update: {
          birth_year?: number | null
          created_at?: string
          id?: string
          real_pet_kind?: string | null
          real_pet_name?: string | null
          status?: string
          updated_at?: string
          withdrawn_at?: string | null
        }
        Relationships: []
      }
      wallet_ledger: {
        Row: {
          balance_after: number
          created_at: string
          currency: Database["public"]["Enums"]["currency"]
          delta: number
          id: number
          idempotency_key: string
          source: string
          source_ref: string | null
          user_id: string
        }
        ComputedFields: never
        Insert: {
          balance_after: number
          created_at?: string
          currency: Database["public"]["Enums"]["currency"]
          delta: number
          id?: never
          idempotency_key: string
          source: string
          source_ref?: string | null
          user_id: string
        }
        Update: {
          balance_after?: number
          created_at?: string
          currency?: Database["public"]["Enums"]["currency"]
          delta?: number
          id?: never
          idempotency_key?: string
          source?: string
          source_ref?: string | null
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "wallet_ledger_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      wallets: {
        Row: {
          balance: number
          currency: Database["public"]["Enums"]["currency"]
          updated_at: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          balance?: number
          currency: Database["public"]["Enums"]["currency"]
          updated_at?: string
          user_id: string
        }
        Update: {
          balance?: number
          currency?: Database["public"]["Enums"]["currency"]
          updated_at?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "wallets_user_id_fkey"
            columns: ["user_id"]
            isOneToOne: false
            referencedRelation: "users"
            referencedColumns: ["id"]
          },
        ]
      }
      withdrawal_reasons: {
        Row: {
          created_at: string
          id: number
          reason: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: never
          reason?: string | null
        }
        Update: {
          created_at?: string
          id?: never
          reason?: string | null
        }
        Relationships: []
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      admin_adjust_points: {
        Args: {
          p_delta: number
          p_idempotency_key: string
          p_reason: string
          p_user_id: string
        }
        Returns: Database["public"]["Tables"]["wallet_ledger"]["Row"]
      }
      admin_find_users: {
        Args: { p_query: string }
        Returns: {
          created_at: string
          email: string | null
          status: string
          user_id: string
        }[]
      }
      answer_series_question: {
        Args: { p_correct: boolean; p_series: string }
        Returns: boolean[]
      }
      buy_decor: { Args: { p_item: string }; Returns: undefined }
      check_in: {
        Args: { p_protect?: boolean }
        Returns: {
          last_day: string
          last_protected_on: string
          month_days: number
          streak: number
        }[]
      }
      choose_pet: {
        Args: { p_species: string }
        Returns: {
          adopted_at: string
          last_fed_at: string | null
          species: string
          total_fed: number
          updated_at: string
          user_id: string
        }
        SetofOptions: {
          from: "*"
          to: "game_pets"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      claim_food: { Args: { p_kind: string }; Returns: number }
      claim_mission: { Args: { p_mission_id: string }; Returns: Json }
      claim_monthly_decor: { Args: Record<PropertyKey, never>; Returns: string }
      equip_decor: {
        Args: { p_item: string; p_on: boolean }
        Returns: undefined
      }
      feed_pet: {
        Args: { p_count: number; p_request: string }
        Returns: number
      }
      my_earned_points: { Args: Record<PropertyKey, never>; Returns: number }
      open_today_box: { Args: Record<PropertyKey, never>; Returns: string }
      play_with_pet: {
        Args: Record<PropertyKey, never>
        Returns: {
          played_on: string
          plays_today: number
          points: number
        }[]
      }
      recent_roulette_wins: {
        Args: { p_min_points?: number }
        Returns: {
          points: number
          won_at: string
        }[]
      }
      request_redemption: {
        Args: { p_idempotency_key: string; p_product_id: string }
        Returns: Json
      }
      reset_affection: { Args: Record<PropertyKey, never>; Returns: undefined }
      reveal_quiz: { Args: { p_kind: string }; Returns: Json }
      set_birth_year: { Args: { p_year: number }; Returns: undefined }
      set_real_pet: {
        Args: { p_kind: string; p_name?: string }
        Returns: undefined
      }
      settle_redemption: {
        Args: {
          p_provider_ref?: string
          p_redemption_id: string
          p_status: string
        }
        Returns: Json
      }
      start_next_pet: {
        Args: { p_affection_title?: string; p_species: string }
        Returns: {
          adopted_at: string
          last_fed_at: string | null
          species: string
          total_fed: number
          updated_at: string
          user_id: string
        }
        SetofOptions: {
          from: "*"
          to: "game_pets"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      submit_quiz: { Args: { p_choice: number; p_kind: string }; Returns: Json }
      today_quiz: { Args: { p_kind: string }; Returns: Json }
      welcome_feed: {
        Args: Record<PropertyKey, never>
        Returns: {
          adopted_at: string
          last_fed_at: string | null
          species: string
          total_fed: number
          updated_at: string
          user_id: string
        }
        SetofOptions: {
          from: "*"
          to: "game_pets"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      withdraw: { Args: { p_reason?: string }; Returns: undefined }
    }
    Enums: {
      currency: "care" | "point"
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
    Enums: {
      currency: ["care", "point"],
    },
  },
} as const
