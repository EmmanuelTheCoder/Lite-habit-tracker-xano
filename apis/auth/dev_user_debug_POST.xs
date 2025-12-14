// Dev-only endpoint: check user existence and password hash length
// This endpoint is guarded by an environment secret: $env.dev_debug_secret
// DO NOT DEPLOY THIS TO PRODUCTION UNLESS YOU KNOW WHAT YOU'RE DOING
// Dev/debug endpoint to verify user existence and password hash length. Requires dev secret in input to guard access.
query "dev/user_debug" verb=POST {
  api_group = "auth"

  input {
    // The user email to look up
    email email filters=trim|lower
  
    // Dev secret to guard this endpoint
    text secret {
      sensitive = true
    }
  }

  stack {
    precondition ($input.secret == $env.dev_debug_secret) {
      error_type = "accessdenied"
      error = "Invalid dev secret"
    }
  
    db.get user {
      field_name = "email"
      field_value = $input.email
    } as $user
  
    // Dev user lookup: whether the user was found
    debug.log {
      value = {
        found: ($user != null)
        email: $input.email
        id   : $user? $user.id: null
      }
    }
  
    // Return the length of the stored password hash (null if not found)
    var $password_length {
      value = ($user != null ? ($user.password|strlen) : null)
    }
  }

  response = {
    found               : ($user != null)
    id                  : $user? $user.id: null
    created_at          : $user? $user.created_at: null
    password_hash_length: $password_length
  }
}