// Send an encouragement message to a partner. Requires auth.
query encouragement verb=POST {
  api_group = "Default"
  auth = "user"

  input {
    // ID of the partner to send encouragement to
    int partner_id
  
    // Encouragement message text
    text message filters=trim
  }

  stack {
    precondition ($input.partner_id > 0) {
      error_type = "inputerror"
      error = "partner_id is required"
    }
  
    precondition (($input.message|strlen) > 0) {
      error_type = "inputerror"
      error = "message is required"
    }
  
    // Verify there is an accepted partner relationship
    db.query accountability_partners {
      where = ($db.accountability_partners.user_id == $auth.id && $db.accountability_partners.partner_id == $input.partner_id && $db.accountability_partners.status == "accepted") || ($db.accountability_partners.user_id == $input.partner_id && $db.accountability_partners.partner_id == $auth.id && $db.accountability_partners.status == "accepted")
      return = {type: "single"}
    } as $relation
  
    precondition ($relation != null) {
      error_type = "accessdenied"
      error = "You are not an accepted partner with that user"
    }
  
    db.add encouragements {
      data = {
        created_at: now
        from_user : $auth.id
        to_user   : $input.partner_id
        message   : $input.message
      }
    } as $encourage
  
    // Best-effort: fetch partner email and send notification
    try_catch {
      try {
        db.get user {
          field_name = "id"
          field_value = $input.partner_id
        } as $partner_user
      
        conditional {
          if ($partner_user != null && $partner_user.email != "") {
            util.template_engine {
              value = """
                Hi {{ $partner_user.name|default('there') }},
                
                {{ $auth.name }} just sent you an encouragement on Habit Tracker:
                
                "{{ $input.message }}"
                
                Keep up the great work!
                """
            } as $email_body
          
            util.send_email {
              api_key = $env.resend_api_key
              service_provider = "resend"
              subject = "You've received an encouragement on Habit Tracker"
              message = $email_body
              to = $partner_user.email
              from = "Habit tracker <onboarding@resend.dev>"
            } as $email_result
          }
        }
      }
    
      catch {
        debug.log {
          value = "Encouragement email failed for user " ~ $input.partner_id
        }
      }
    }
  
    var $result {
      value = {success: true, encouragement: $encourage}
    }
  }

  response = $result
}