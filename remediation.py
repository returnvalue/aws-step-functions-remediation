import json

def isolate_handler(event, context):
    instance_id = event.get('instance_id', 'unknown')
    print(f"Remediation: Isolating instance {instance_id}")
    return {"status": "SUCCESS", "instance_id": instance_id, "action": "isolated"}

def snapshot_handler(event, context):
    instance_id = event.get('instance_id', 'unknown')
    print(f"Remediation: Taking snapshot of instance {instance_id}")
    return {"status": "SUCCESS", "instance_id": instance_id, "snapshot_id": "snap-12345"}

def notify_handler(event, context):
    instance_id = event.get('instance_id', 'unknown')
    print(f"Remediation: Notifying security team for instance {instance_id}")
    return {"status": "SUCCESS", "instance_id": instance_id, "message": "Security notified"}
