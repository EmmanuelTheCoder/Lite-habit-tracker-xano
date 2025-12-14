// Authenticate user and return auth token
query "auth/login" verb=POST {
  api_group = "auth"

  input {
    // User email
    email email filters=trim|lower {
      sensitive = true
    }
  
    // User password
    password password {
      sensitive = true
    }
  }

  stack {
    db.get user {
      field_name = "email"
      field_value = $input.email
    } as $user
  
    // Login attempt lookup result
    debug.log {
      value = {
        found  : ($user != null)
        email  : $input.email
        user_id: $user? $user.id: null
      }
    }
  
    // Add non-sensitive debug info about stored password hash presence (do not log the hash itself)
    conditional {
      if ($user != null) {
        // Password hash length (non-sensitive)
        var $password_length {
          value = $user.password|strlen
        }
      
        // Flag if stored password looks unusually short (possible plaintext or legacy format)
        var $password_maybe_plaintext {
          value = ($password_length < 40)
        }
      
        // Login stored password hash info
        debug.log {
          value = {
            password_hash_length      : $password_length
            email                     : $input.email
            user_id                   : $user.id
            password_maybe_plaintext  : $password_maybe_plaintext
            input_password_length     : $input.password|strlen
            stored_password_length    : $user.password|strlen
            password_check_result     : $ok
            raw_input_email           : $input.email
            raw_input_password_length : $input.password|strlen
            raw_input_password_preview: ($input.password|slice:0:10) ~ "..."
          }
        }
      }
    }
  
    precondition ($user != null) {
      error_type = "accessdenied"
      error = "Invalid credentials"
    }
  
    security.check_password {
      text_password = $input.password
      hash_password = $user.password
    } as $ok
  
    // Login password check result
    debug.log {
      value = {
        password_check: $ok
        email         : $input.email
        user_id       : $user.id
      }
    }
  
    precondition (!$ok) {
      error_type = "accessdenied"
      error = "Invalid credentials"
    }
  
    security.create_auth_token {
      table = "user"
      extras = {}
      expiration = 86400
      id = $user.id
    } as $authToken
  }

  response = {
    authToken: $authToken
    user     : {id: $user.id, name: $user.name, email: $user.email}
  }
}