public class CareBenefitServiceQueueable implements Queueable, Database.AllowsCallouts  {
    private List<Id> recordIds;

    public CareBenefitServiceQueueable(List<Id> recordIds) {
        this.recordIds = recordIds;
    }

    public void execute(QueueableContext context) {
        List<CareBenefitVerifyRequest__c> requests = [
            SELECT Id, Patient__c, Provider__c, Insurance__c, Service_Type__c,
                   Service_Date__c, ICD10_Code__c, CPT_Code__c
            FROM CareBenefitVerifyRequest__c
            WHERE Id IN :recordIds
        ];

        List<CareBenefitVerifyRequest__c> recordsToUpdate = new List<CareBenefitVerifyRequest__c>();
        Http http = new Http();

        for (CareBenefitVerifyRequest__c req : requests) {
            HttpRequest httpRequest = new HttpRequest();
            httpRequest.setEndpoint('callout:BenefitVerificationAPI');
            httpRequest.setMethod('POST');
            httpRequest.setHeader('Content-Type', 'application/json');

            Map<String, Object> requestBody = new Map<String, Object>{
                'Patient__c' => req.Patient__c,
                'Provider__c' => req.Provider__c,
                'Insurance__c' => req.Insurance__c,
                'Service_Type__c' => req.Service_Type__c,
                'Service_Date__c' => req.Service_Date__c != null ? String.valueOf(req.Service_Date__c) : null,
                'ICD10_Code__c' => req.ICD10_Code__c,
                'CPT_Code__c' => req.CPT_Code__c
            };

            httpRequest.setBody(JSON.serialize(requestBody));

            try {
                HttpResponse response = http.send(httpRequest);
                if (response.getStatusCode() == 200) {
                    Map<String, Object> res = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                    req.Status__c = (String)res.get('status');
                    req.Status_Reason__c = (String)res.get('statusReason');
                } else {
                    req.Status__c = 'Error';
                    req.Status_Reason__c = 'HTTP ' + response.getStatusCode();
                }
            } catch (Exception e) {
                req.Status__c = 'Error';
                req.Status_Reason__c = 'Exception: ' + e.getMessage();
                System.debug('Callout exception: ' + e.getMessage());
            }

            recordsToUpdate.add(req);
        }

        if (!recordsToUpdate.isEmpty()) {
            try {
                update recordsToUpdate;
            } catch (Exception ex) {
                System.debug('Failed to update CareBenefitVerifyRequest__c records: ' + ex.getMessage());
            }
        }
    }

}