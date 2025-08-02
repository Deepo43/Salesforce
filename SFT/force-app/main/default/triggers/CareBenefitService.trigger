trigger CareBenefitService on CareBenefitVerifyRequest__c (after insert) {
   if (Trigger.isAfter && Trigger.isInsert) {
        List<Id> recordIds = new List<Id>();

        for (CareBenefitVerifyRequest__c req : Trigger.new) {
            recordIds.add(req.Id);
        }

        if (!recordIds.isEmpty()) {
            System.enqueueJob(new CareBenefitServiceQueueable(recordIds));
        }
    }
  
}