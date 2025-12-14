// Invite or add an accountability partner. If the partner exists as a user, create pending relationship; otherwise create a pending invite record. Requires auth.
query partners verb=POST {
  api_group = "Default"
  auth = "user"

  input {
    // Email address of the partner to invite
    text partner_email filters=trim|lower
  
    // Optional personal message to send with the invite
    text message? filters=trim
  }

  stack {
    precondition (($input.partner_email|strlen) > 3) {
      error_type = "inputerror"
      error = "partner_email is required"
    }
  
    db.get user {
      field_name = "email"
      field_value = $input.partner_email
    } as $existing_user
  
    conditional {
      if ($existing_user != null) {
        // Create partner relationship record as pending
        db.add accountability_partners {
          data = {
            created_at: now
            user_id   : $auth.id
            partner_id: $existing_user.id
            status    : "pending"
            message   : $input.message
          }
        } as $invite
      
        // Attempt to notify the existing user by email
        try_catch {
          try {
            util.template_engine {
              value = """
                Hi {{ $existing_user.name|default('there') }},
                
                {{ $auth.name }} has invited you to be an accountability partner on Habit Tracker.
                
                Message from inviter:
                {{ $input.message }}
                
                Accept the invite in the app to start supporting each other!
                """
            } as $email_body
          
            util.send_email {
              api_key = $env.resend_api_key
              service_provider = "resend"
              subject = "You've been invited to join as an accountability partner"
              message = $email_body
              to = $existing_user.email
              from = "Habit tracker <onboarding@resend.dev>"
            } as $email_result
          }
        
          catch {
            debug.log {
              value = "Invite email send failed for user " ~ ($existing_user.email|default:"(no-email)")
            }
          }
        }
      }
    
      else {
        // Partner not a user yet - create a lightweight invite record in accountability_partners
        db.add accountability_partners {
          data = {
            created_at   : now
            user_id      : $auth.id
            partner_email: $input.partner_email
            status       : "pending"
            message      : $input.message
          }
        } as $invite
      
        // Try to send an email to the invited address (best-effort)
        try_catch {
          try {
            util.template_engine {
              value = """
                Hi there,
                
                {{ $auth.name }} has invited you to join Habit Tracker as an accountability partner.
                
                If you already have an account, accept their invite in the app. If not, sign up with this email to connect.
                
                Message from inviter:
                {{ $input.message }}
                """
            } as $email_body
          
            util.send_email {
              api_key = $env.resend_api_key
              service_provider = "resend"
              subject = "You're invited to join Habit Tracker"
              message = $email_body
              to = $input.partner_email
              from = "Habit tracker <onboarding@resend.dev>"
            } as $email_result
          }
        
          catch {
            debug.log {
              value = "Invite email send failed for address " ~ $input.partner_email
            }
          }
        }
      }
    }
  
    var $result {
      value = {success: true, invite: $invite}
    }
  }

  response = $result
}